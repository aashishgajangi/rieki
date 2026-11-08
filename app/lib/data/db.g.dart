// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'db.dart';

// ignore_for_file: type=lint
class $BusinessesTable extends Businesses with TableInfo<$BusinessesTable, BusinessRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BusinessesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 120),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BusinessType, String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<BusinessType>($BusinessesTable.$convertertype);
  @override
  late final GeneratedColumnWithTypeConverter<GstScheme, String> gstScheme = GeneratedColumn<String>(
    'gst_scheme',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<GstScheme>($BusinessesTable.$convertergstScheme);
  static const VerificationMeta _stateCodeMeta = const VerificationMeta('stateCode');
  @override
  late final GeneratedColumn<String> stateCode = GeneratedColumn<String>(
    'state_code',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 2, maxTextLength: 2),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gstinMeta = const VerificationMeta('gstin');
  @override
  late final GeneratedColumn<String> gstin = GeneratedColumn<String>(
    'gstin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _packIdMeta = const VerificationMeta('packId');
  @override
  late final GeneratedColumn<String> packId = GeneratedColumn<String>(
    'pack_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _upiIdMeta = const VerificationMeta('upiId');
  @override
  late final GeneratedColumn<String> upiId = GeneratedColumn<String>(
    'upi_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _invoiceNoteMeta = const VerificationMeta('invoiceNote');
  @override
  late final GeneratedColumn<String> invoiceNote = GeneratedColumn<String>(
    'invoice_note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _tallyLedgersMeta = const VerificationMeta('tallyLedgers');
  @override
  late final GeneratedColumn<String> tallyLedgers = GeneratedColumn<String>(
    'tally_ledgers',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    gstScheme,
    stateCode,
    gstin,
    packId,
    createdAt,
    address,
    phone,
    email,
    upiId,
    invoiceNote,
    tallyLedgers,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'businesses';
  @override
  VerificationContext validateIntegrity(Insertable<BusinessRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('state_code')) {
      context.handle(_stateCodeMeta, stateCode.isAcceptableOrUnknown(data['state_code']!, _stateCodeMeta));
    } else if (isInserting) {
      context.missing(_stateCodeMeta);
    }
    if (data.containsKey('gstin')) {
      context.handle(_gstinMeta, gstin.isAcceptableOrUnknown(data['gstin']!, _gstinMeta));
    }
    if (data.containsKey('pack_id')) {
      context.handle(_packIdMeta, packId.isAcceptableOrUnknown(data['pack_id']!, _packIdMeta));
    } else if (isInserting) {
      context.missing(_packIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta, address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    if (data.containsKey('phone')) {
      context.handle(_phoneMeta, phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta));
    }
    if (data.containsKey('email')) {
      context.handle(_emailMeta, email.isAcceptableOrUnknown(data['email']!, _emailMeta));
    }
    if (data.containsKey('upi_id')) {
      context.handle(_upiIdMeta, upiId.isAcceptableOrUnknown(data['upi_id']!, _upiIdMeta));
    }
    if (data.containsKey('invoice_note')) {
      context.handle(_invoiceNoteMeta, invoiceNote.isAcceptableOrUnknown(data['invoice_note']!, _invoiceNoteMeta));
    }
    if (data.containsKey('tally_ledgers')) {
      context.handle(_tallyLedgersMeta, tallyLedgers.isAcceptableOrUnknown(data['tally_ledgers']!, _tallyLedgersMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BusinessRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BusinessRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      type: $BusinessesTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      ),
      gstScheme: $BusinessesTable.$convertergstScheme.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gst_scheme'])!,
      ),
      stateCode: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}state_code'])!,
      gstin: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gstin']),
      packId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}pack_id'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      address: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}address'])!,
      phone: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}phone'])!,
      email: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}email'])!,
      upiId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}upi_id'])!,
      invoiceNote: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}invoice_note'])!,
      tallyLedgers: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}tally_ledgers'])!,
    );
  }

  @override
  $BusinessesTable createAlias(String alias) {
    return $BusinessesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BusinessType, String, String> $convertertype = const EnumNameConverter<BusinessType>(
    BusinessType.values,
  );
  static JsonTypeConverter2<GstScheme, String, String> $convertergstScheme = const EnumNameConverter<GstScheme>(
    GstScheme.values,
  );
}

class BusinessRow extends DataClass implements Insertable<BusinessRow> {
  final int id;
  final String name;
  final BusinessType type;
  final GstScheme gstScheme;
  final String stateCode;
  final String? gstin;
  final String packId;
  final DateTime createdAt;

  /// Printed on invoices (schema v9).
  final String address;
  final String phone;
  final String email;

  /// UPI ID for a "scan to pay" QR on invoices, e.g. shop@okicici.
  final String upiId;
  final String invoiceNote;

  /// Ledger names for the Tally export, as JSON (schema v13). Empty = defaults.
  final String tallyLedgers;
  const BusinessRow({
    required this.id,
    required this.name,
    required this.type,
    required this.gstScheme,
    required this.stateCode,
    this.gstin,
    required this.packId,
    required this.createdAt,
    required this.address,
    required this.phone,
    required this.email,
    required this.upiId,
    required this.invoiceNote,
    required this.tallyLedgers,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    {
      map['type'] = Variable<String>($BusinessesTable.$convertertype.toSql(type));
    }
    {
      map['gst_scheme'] = Variable<String>($BusinessesTable.$convertergstScheme.toSql(gstScheme));
    }
    map['state_code'] = Variable<String>(stateCode);
    if (!nullToAbsent || gstin != null) {
      map['gstin'] = Variable<String>(gstin);
    }
    map['pack_id'] = Variable<String>(packId);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['address'] = Variable<String>(address);
    map['phone'] = Variable<String>(phone);
    map['email'] = Variable<String>(email);
    map['upi_id'] = Variable<String>(upiId);
    map['invoice_note'] = Variable<String>(invoiceNote);
    map['tally_ledgers'] = Variable<String>(tallyLedgers);
    return map;
  }

  BusinessesCompanion toCompanion(bool nullToAbsent) {
    return BusinessesCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      gstScheme: Value(gstScheme),
      stateCode: Value(stateCode),
      gstin: gstin == null && nullToAbsent ? const Value.absent() : Value(gstin),
      packId: Value(packId),
      createdAt: Value(createdAt),
      address: Value(address),
      phone: Value(phone),
      email: Value(email),
      upiId: Value(upiId),
      invoiceNote: Value(invoiceNote),
      tallyLedgers: Value(tallyLedgers),
    );
  }

  factory BusinessRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BusinessRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: $BusinessesTable.$convertertype.fromJson(serializer.fromJson<String>(json['type'])),
      gstScheme: $BusinessesTable.$convertergstScheme.fromJson(serializer.fromJson<String>(json['gstScheme'])),
      stateCode: serializer.fromJson<String>(json['stateCode']),
      gstin: serializer.fromJson<String?>(json['gstin']),
      packId: serializer.fromJson<String>(json['packId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      address: serializer.fromJson<String>(json['address']),
      phone: serializer.fromJson<String>(json['phone']),
      email: serializer.fromJson<String>(json['email']),
      upiId: serializer.fromJson<String>(json['upiId']),
      invoiceNote: serializer.fromJson<String>(json['invoiceNote']),
      tallyLedgers: serializer.fromJson<String>(json['tallyLedgers']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>($BusinessesTable.$convertertype.toJson(type)),
      'gstScheme': serializer.toJson<String>($BusinessesTable.$convertergstScheme.toJson(gstScheme)),
      'stateCode': serializer.toJson<String>(stateCode),
      'gstin': serializer.toJson<String?>(gstin),
      'packId': serializer.toJson<String>(packId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'address': serializer.toJson<String>(address),
      'phone': serializer.toJson<String>(phone),
      'email': serializer.toJson<String>(email),
      'upiId': serializer.toJson<String>(upiId),
      'invoiceNote': serializer.toJson<String>(invoiceNote),
      'tallyLedgers': serializer.toJson<String>(tallyLedgers),
    };
  }

  BusinessRow copyWith({
    int? id,
    String? name,
    BusinessType? type,
    GstScheme? gstScheme,
    String? stateCode,
    Value<String?> gstin = const Value.absent(),
    String? packId,
    DateTime? createdAt,
    String? address,
    String? phone,
    String? email,
    String? upiId,
    String? invoiceNote,
    String? tallyLedgers,
  }) => BusinessRow(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    gstScheme: gstScheme ?? this.gstScheme,
    stateCode: stateCode ?? this.stateCode,
    gstin: gstin.present ? gstin.value : this.gstin,
    packId: packId ?? this.packId,
    createdAt: createdAt ?? this.createdAt,
    address: address ?? this.address,
    phone: phone ?? this.phone,
    email: email ?? this.email,
    upiId: upiId ?? this.upiId,
    invoiceNote: invoiceNote ?? this.invoiceNote,
    tallyLedgers: tallyLedgers ?? this.tallyLedgers,
  );
  BusinessRow copyWithCompanion(BusinessesCompanion data) {
    return BusinessRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      gstScheme: data.gstScheme.present ? data.gstScheme.value : this.gstScheme,
      stateCode: data.stateCode.present ? data.stateCode.value : this.stateCode,
      gstin: data.gstin.present ? data.gstin.value : this.gstin,
      packId: data.packId.present ? data.packId.value : this.packId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      address: data.address.present ? data.address.value : this.address,
      phone: data.phone.present ? data.phone.value : this.phone,
      email: data.email.present ? data.email.value : this.email,
      upiId: data.upiId.present ? data.upiId.value : this.upiId,
      invoiceNote: data.invoiceNote.present ? data.invoiceNote.value : this.invoiceNote,
      tallyLedgers: data.tallyLedgers.present ? data.tallyLedgers.value : this.tallyLedgers,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BusinessRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('gstScheme: $gstScheme, ')
          ..write('stateCode: $stateCode, ')
          ..write('gstin: $gstin, ')
          ..write('packId: $packId, ')
          ..write('createdAt: $createdAt, ')
          ..write('address: $address, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('upiId: $upiId, ')
          ..write('invoiceNote: $invoiceNote, ')
          ..write('tallyLedgers: $tallyLedgers')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    gstScheme,
    stateCode,
    gstin,
    packId,
    createdAt,
    address,
    phone,
    email,
    upiId,
    invoiceNote,
    tallyLedgers,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BusinessRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.gstScheme == this.gstScheme &&
          other.stateCode == this.stateCode &&
          other.gstin == this.gstin &&
          other.packId == this.packId &&
          other.createdAt == this.createdAt &&
          other.address == this.address &&
          other.phone == this.phone &&
          other.email == this.email &&
          other.upiId == this.upiId &&
          other.invoiceNote == this.invoiceNote &&
          other.tallyLedgers == this.tallyLedgers);
}

class BusinessesCompanion extends UpdateCompanion<BusinessRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<BusinessType> type;
  final Value<GstScheme> gstScheme;
  final Value<String> stateCode;
  final Value<String?> gstin;
  final Value<String> packId;
  final Value<DateTime> createdAt;
  final Value<String> address;
  final Value<String> phone;
  final Value<String> email;
  final Value<String> upiId;
  final Value<String> invoiceNote;
  final Value<String> tallyLedgers;
  const BusinessesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.gstScheme = const Value.absent(),
    this.stateCode = const Value.absent(),
    this.gstin = const Value.absent(),
    this.packId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.address = const Value.absent(),
    this.phone = const Value.absent(),
    this.email = const Value.absent(),
    this.upiId = const Value.absent(),
    this.invoiceNote = const Value.absent(),
    this.tallyLedgers = const Value.absent(),
  });
  BusinessesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required BusinessType type,
    required GstScheme gstScheme,
    required String stateCode,
    this.gstin = const Value.absent(),
    required String packId,
    this.createdAt = const Value.absent(),
    this.address = const Value.absent(),
    this.phone = const Value.absent(),
    this.email = const Value.absent(),
    this.upiId = const Value.absent(),
    this.invoiceNote = const Value.absent(),
    this.tallyLedgers = const Value.absent(),
  }) : name = Value(name),
       type = Value(type),
       gstScheme = Value(gstScheme),
       stateCode = Value(stateCode),
       packId = Value(packId);
  static Insertable<BusinessRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? gstScheme,
    Expression<String>? stateCode,
    Expression<String>? gstin,
    Expression<String>? packId,
    Expression<DateTime>? createdAt,
    Expression<String>? address,
    Expression<String>? phone,
    Expression<String>? email,
    Expression<String>? upiId,
    Expression<String>? invoiceNote,
    Expression<String>? tallyLedgers,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (gstScheme != null) 'gst_scheme': gstScheme,
      if (stateCode != null) 'state_code': stateCode,
      if (gstin != null) 'gstin': gstin,
      if (packId != null) 'pack_id': packId,
      if (createdAt != null) 'created_at': createdAt,
      if (address != null) 'address': address,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (upiId != null) 'upi_id': upiId,
      if (invoiceNote != null) 'invoice_note': invoiceNote,
      if (tallyLedgers != null) 'tally_ledgers': tallyLedgers,
    });
  }

  BusinessesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<BusinessType>? type,
    Value<GstScheme>? gstScheme,
    Value<String>? stateCode,
    Value<String?>? gstin,
    Value<String>? packId,
    Value<DateTime>? createdAt,
    Value<String>? address,
    Value<String>? phone,
    Value<String>? email,
    Value<String>? upiId,
    Value<String>? invoiceNote,
    Value<String>? tallyLedgers,
  }) {
    return BusinessesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      gstScheme: gstScheme ?? this.gstScheme,
      stateCode: stateCode ?? this.stateCode,
      gstin: gstin ?? this.gstin,
      packId: packId ?? this.packId,
      createdAt: createdAt ?? this.createdAt,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      upiId: upiId ?? this.upiId,
      invoiceNote: invoiceNote ?? this.invoiceNote,
      tallyLedgers: tallyLedgers ?? this.tallyLedgers,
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
    if (type.present) {
      map['type'] = Variable<String>($BusinessesTable.$convertertype.toSql(type.value));
    }
    if (gstScheme.present) {
      map['gst_scheme'] = Variable<String>($BusinessesTable.$convertergstScheme.toSql(gstScheme.value));
    }
    if (stateCode.present) {
      map['state_code'] = Variable<String>(stateCode.value);
    }
    if (gstin.present) {
      map['gstin'] = Variable<String>(gstin.value);
    }
    if (packId.present) {
      map['pack_id'] = Variable<String>(packId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (upiId.present) {
      map['upi_id'] = Variable<String>(upiId.value);
    }
    if (invoiceNote.present) {
      map['invoice_note'] = Variable<String>(invoiceNote.value);
    }
    if (tallyLedgers.present) {
      map['tally_ledgers'] = Variable<String>(tallyLedgers.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BusinessesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('gstScheme: $gstScheme, ')
          ..write('stateCode: $stateCode, ')
          ..write('gstin: $gstin, ')
          ..write('packId: $packId, ')
          ..write('createdAt: $createdAt, ')
          ..write('address: $address, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('upiId: $upiId, ')
          ..write('invoiceNote: $invoiceNote, ')
          ..write('tallyLedgers: $tallyLedgers')
          ..write(')'))
        .toString();
  }
}

class $ItemsTable extends Items with TableInfo<$ItemsTable, ItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ItemsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 120),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ItemKind, String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ItemKind>($ItemsTable.$converterkind);
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _stockUnitMeta = const VerificationMeta('stockUnit');
  @override
  late final GeneratedColumn<String> stockUnit = GeneratedColumn<String>(
    'stock_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Tracking, String> tracking = GeneratedColumn<String>(
    'tracking',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Tracking>($ItemsTable.$convertertracking);
  static const VerificationMeta _expiryTrackedMeta = const VerificationMeta('expiryTracked');
  @override
  late final GeneratedColumn<bool> expiryTracked = GeneratedColumn<bool>(
    'expiry_tracked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("expiry_tracked" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _shelfLifeDaysMeta = const VerificationMeta('shelfLifeDays');
  @override
  late final GeneratedColumn<int> shelfLifeDays = GeneratedColumn<int>(
    'shelf_life_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _warrantyTrackedMeta = const VerificationMeta('warrantyTracked');
  @override
  late final GeneratedColumn<bool> warrantyTracked = GeneratedColumn<bool>(
    'warranty_tracked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("warranty_tracked" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _warrantyMonthsMeta = const VerificationMeta('warrantyMonths');
  @override
  late final GeneratedColumn<int> warrantyMonths = GeneratedColumn<int>(
    'warranty_months',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> gstRate = GeneratedColumn<String>(
    'gst_rate',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ItemsTable.$convertergstRate);
  static const VerificationMeta _hsnMeta = const VerificationMeta('hsn');
  @override
  late final GeneratedColumn<String> hsn = GeneratedColumn<String>(
    'hsn',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational?, String> standardCost = GeneratedColumn<String>(
    'standard_cost',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Rational?>($ItemsTable.$converterstandardCostn);
  @override
  late final GeneratedColumnWithTypeConverter<Rational?, String> salePrice = GeneratedColumn<String>(
    'sale_price',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Rational?>($ItemsTable.$convertersalePricen);
  static const VerificationMeta _archivedMeta = const VerificationMeta('archived');
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("archived" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational?, String> minStock = GeneratedColumn<String>(
    'min_stock',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Rational?>($ItemsTable.$converterminStockn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    kind,
    category,
    stockUnit,
    tracking,
    expiryTracked,
    shelfLifeDays,
    warrantyTracked,
    warrantyMonths,
    gstRate,
    hsn,
    standardCost,
    salePrice,
    archived,
    minStock,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'items';
  @override
  VerificationContext validateIntegrity(Insertable<ItemRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta, category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    }
    if (data.containsKey('stock_unit')) {
      context.handle(_stockUnitMeta, stockUnit.isAcceptableOrUnknown(data['stock_unit']!, _stockUnitMeta));
    } else if (isInserting) {
      context.missing(_stockUnitMeta);
    }
    if (data.containsKey('expiry_tracked')) {
      context.handle(
        _expiryTrackedMeta,
        expiryTracked.isAcceptableOrUnknown(data['expiry_tracked']!, _expiryTrackedMeta),
      );
    }
    if (data.containsKey('shelf_life_days')) {
      context.handle(
        _shelfLifeDaysMeta,
        shelfLifeDays.isAcceptableOrUnknown(data['shelf_life_days']!, _shelfLifeDaysMeta),
      );
    }
    if (data.containsKey('warranty_tracked')) {
      context.handle(
        _warrantyTrackedMeta,
        warrantyTracked.isAcceptableOrUnknown(data['warranty_tracked']!, _warrantyTrackedMeta),
      );
    }
    if (data.containsKey('warranty_months')) {
      context.handle(
        _warrantyMonthsMeta,
        warrantyMonths.isAcceptableOrUnknown(data['warranty_months']!, _warrantyMonthsMeta),
      );
    }
    if (data.containsKey('hsn')) {
      context.handle(_hsnMeta, hsn.isAcceptableOrUnknown(data['hsn']!, _hsnMeta));
    }
    if (data.containsKey('archived')) {
      context.handle(_archivedMeta, archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      kind: $ItemsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ),
      category: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}category'])!,
      stockUnit: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}stock_unit'])!,
      tracking: $ItemsTable.$convertertracking.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}tracking'])!,
      ),
      expiryTracked: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}expiry_tracked'])!,
      shelfLifeDays: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}shelf_life_days']),
      warrantyTracked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}warranty_tracked'],
      )!,
      warrantyMonths: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}warranty_months']),
      gstRate: $ItemsTable.$convertergstRate.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gst_rate'])!,
      ),
      hsn: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}hsn'])!,
      standardCost: $ItemsTable.$converterstandardCostn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}standard_cost']),
      ),
      salePrice: $ItemsTable.$convertersalePricen.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sale_price']),
      ),
      archived: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}archived'])!,
      minStock: $ItemsTable.$converterminStockn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}min_stock']),
      ),
    );
  }

  @override
  $ItemsTable createAlias(String alias) {
    return $ItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ItemKind, String, String> $converterkind = const EnumNameConverter<ItemKind>(
    ItemKind.values,
  );
  static JsonTypeConverter2<Tracking, String, String> $convertertracking = const EnumNameConverter<Tracking>(
    Tracking.values,
  );
  static TypeConverter<Rational, String> $convertergstRate = _r;
  static TypeConverter<Rational, String> $converterstandardCost = _r;
  static TypeConverter<Rational?, String?> $converterstandardCostn = NullAwareTypeConverter.wrap(
    $converterstandardCost,
  );
  static TypeConverter<Rational, String> $convertersalePrice = _r;
  static TypeConverter<Rational?, String?> $convertersalePricen = NullAwareTypeConverter.wrap($convertersalePrice);
  static TypeConverter<Rational, String> $converterminStock = _r;
  static TypeConverter<Rational?, String?> $converterminStockn = NullAwareTypeConverter.wrap($converterminStock);
}

class ItemRow extends DataClass implements Insertable<ItemRow> {
  final int id;
  final String name;
  final ItemKind kind;
  final String category;
  final String stockUnit;
  final Tracking tracking;
  final bool expiryTracked;
  final int? shelfLifeDays;
  final bool warrantyTracked;
  final int? warrantyMonths;
  final Rational gstRate;
  final String hsn;

  /// Planning cost per stock unit until purchases exist (docs R4).
  final Rational? standardCost;
  final Rational? salePrice;
  final bool archived;

  /// Alert when stock falls to this level (stock unit). Null = automatic
  /// suggestion from usage once there is enough history (schema v9).
  final Rational? minStock;
  const ItemRow({
    required this.id,
    required this.name,
    required this.kind,
    required this.category,
    required this.stockUnit,
    required this.tracking,
    required this.expiryTracked,
    this.shelfLifeDays,
    required this.warrantyTracked,
    this.warrantyMonths,
    required this.gstRate,
    required this.hsn,
    this.standardCost,
    this.salePrice,
    required this.archived,
    this.minStock,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    {
      map['kind'] = Variable<String>($ItemsTable.$converterkind.toSql(kind));
    }
    map['category'] = Variable<String>(category);
    map['stock_unit'] = Variable<String>(stockUnit);
    {
      map['tracking'] = Variable<String>($ItemsTable.$convertertracking.toSql(tracking));
    }
    map['expiry_tracked'] = Variable<bool>(expiryTracked);
    if (!nullToAbsent || shelfLifeDays != null) {
      map['shelf_life_days'] = Variable<int>(shelfLifeDays);
    }
    map['warranty_tracked'] = Variable<bool>(warrantyTracked);
    if (!nullToAbsent || warrantyMonths != null) {
      map['warranty_months'] = Variable<int>(warrantyMonths);
    }
    {
      map['gst_rate'] = Variable<String>($ItemsTable.$convertergstRate.toSql(gstRate));
    }
    map['hsn'] = Variable<String>(hsn);
    if (!nullToAbsent || standardCost != null) {
      map['standard_cost'] = Variable<String>($ItemsTable.$converterstandardCostn.toSql(standardCost));
    }
    if (!nullToAbsent || salePrice != null) {
      map['sale_price'] = Variable<String>($ItemsTable.$convertersalePricen.toSql(salePrice));
    }
    map['archived'] = Variable<bool>(archived);
    if (!nullToAbsent || minStock != null) {
      map['min_stock'] = Variable<String>($ItemsTable.$converterminStockn.toSql(minStock));
    }
    return map;
  }

  ItemsCompanion toCompanion(bool nullToAbsent) {
    return ItemsCompanion(
      id: Value(id),
      name: Value(name),
      kind: Value(kind),
      category: Value(category),
      stockUnit: Value(stockUnit),
      tracking: Value(tracking),
      expiryTracked: Value(expiryTracked),
      shelfLifeDays: shelfLifeDays == null && nullToAbsent ? const Value.absent() : Value(shelfLifeDays),
      warrantyTracked: Value(warrantyTracked),
      warrantyMonths: warrantyMonths == null && nullToAbsent ? const Value.absent() : Value(warrantyMonths),
      gstRate: Value(gstRate),
      hsn: Value(hsn),
      standardCost: standardCost == null && nullToAbsent ? const Value.absent() : Value(standardCost),
      salePrice: salePrice == null && nullToAbsent ? const Value.absent() : Value(salePrice),
      archived: Value(archived),
      minStock: minStock == null && nullToAbsent ? const Value.absent() : Value(minStock),
    );
  }

  factory ItemRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: $ItemsTable.$converterkind.fromJson(serializer.fromJson<String>(json['kind'])),
      category: serializer.fromJson<String>(json['category']),
      stockUnit: serializer.fromJson<String>(json['stockUnit']),
      tracking: $ItemsTable.$convertertracking.fromJson(serializer.fromJson<String>(json['tracking'])),
      expiryTracked: serializer.fromJson<bool>(json['expiryTracked']),
      shelfLifeDays: serializer.fromJson<int?>(json['shelfLifeDays']),
      warrantyTracked: serializer.fromJson<bool>(json['warrantyTracked']),
      warrantyMonths: serializer.fromJson<int?>(json['warrantyMonths']),
      gstRate: serializer.fromJson<Rational>(json['gstRate']),
      hsn: serializer.fromJson<String>(json['hsn']),
      standardCost: serializer.fromJson<Rational?>(json['standardCost']),
      salePrice: serializer.fromJson<Rational?>(json['salePrice']),
      archived: serializer.fromJson<bool>(json['archived']),
      minStock: serializer.fromJson<Rational?>(json['minStock']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>($ItemsTable.$converterkind.toJson(kind)),
      'category': serializer.toJson<String>(category),
      'stockUnit': serializer.toJson<String>(stockUnit),
      'tracking': serializer.toJson<String>($ItemsTable.$convertertracking.toJson(tracking)),
      'expiryTracked': serializer.toJson<bool>(expiryTracked),
      'shelfLifeDays': serializer.toJson<int?>(shelfLifeDays),
      'warrantyTracked': serializer.toJson<bool>(warrantyTracked),
      'warrantyMonths': serializer.toJson<int?>(warrantyMonths),
      'gstRate': serializer.toJson<Rational>(gstRate),
      'hsn': serializer.toJson<String>(hsn),
      'standardCost': serializer.toJson<Rational?>(standardCost),
      'salePrice': serializer.toJson<Rational?>(salePrice),
      'archived': serializer.toJson<bool>(archived),
      'minStock': serializer.toJson<Rational?>(minStock),
    };
  }

  ItemRow copyWith({
    int? id,
    String? name,
    ItemKind? kind,
    String? category,
    String? stockUnit,
    Tracking? tracking,
    bool? expiryTracked,
    Value<int?> shelfLifeDays = const Value.absent(),
    bool? warrantyTracked,
    Value<int?> warrantyMonths = const Value.absent(),
    Rational? gstRate,
    String? hsn,
    Value<Rational?> standardCost = const Value.absent(),
    Value<Rational?> salePrice = const Value.absent(),
    bool? archived,
    Value<Rational?> minStock = const Value.absent(),
  }) => ItemRow(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    category: category ?? this.category,
    stockUnit: stockUnit ?? this.stockUnit,
    tracking: tracking ?? this.tracking,
    expiryTracked: expiryTracked ?? this.expiryTracked,
    shelfLifeDays: shelfLifeDays.present ? shelfLifeDays.value : this.shelfLifeDays,
    warrantyTracked: warrantyTracked ?? this.warrantyTracked,
    warrantyMonths: warrantyMonths.present ? warrantyMonths.value : this.warrantyMonths,
    gstRate: gstRate ?? this.gstRate,
    hsn: hsn ?? this.hsn,
    standardCost: standardCost.present ? standardCost.value : this.standardCost,
    salePrice: salePrice.present ? salePrice.value : this.salePrice,
    archived: archived ?? this.archived,
    minStock: minStock.present ? minStock.value : this.minStock,
  );
  ItemRow copyWithCompanion(ItemsCompanion data) {
    return ItemRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      category: data.category.present ? data.category.value : this.category,
      stockUnit: data.stockUnit.present ? data.stockUnit.value : this.stockUnit,
      tracking: data.tracking.present ? data.tracking.value : this.tracking,
      expiryTracked: data.expiryTracked.present ? data.expiryTracked.value : this.expiryTracked,
      shelfLifeDays: data.shelfLifeDays.present ? data.shelfLifeDays.value : this.shelfLifeDays,
      warrantyTracked: data.warrantyTracked.present ? data.warrantyTracked.value : this.warrantyTracked,
      warrantyMonths: data.warrantyMonths.present ? data.warrantyMonths.value : this.warrantyMonths,
      gstRate: data.gstRate.present ? data.gstRate.value : this.gstRate,
      hsn: data.hsn.present ? data.hsn.value : this.hsn,
      standardCost: data.standardCost.present ? data.standardCost.value : this.standardCost,
      salePrice: data.salePrice.present ? data.salePrice.value : this.salePrice,
      archived: data.archived.present ? data.archived.value : this.archived,
      minStock: data.minStock.present ? data.minStock.value : this.minStock,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('category: $category, ')
          ..write('stockUnit: $stockUnit, ')
          ..write('tracking: $tracking, ')
          ..write('expiryTracked: $expiryTracked, ')
          ..write('shelfLifeDays: $shelfLifeDays, ')
          ..write('warrantyTracked: $warrantyTracked, ')
          ..write('warrantyMonths: $warrantyMonths, ')
          ..write('gstRate: $gstRate, ')
          ..write('hsn: $hsn, ')
          ..write('standardCost: $standardCost, ')
          ..write('salePrice: $salePrice, ')
          ..write('archived: $archived, ')
          ..write('minStock: $minStock')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    kind,
    category,
    stockUnit,
    tracking,
    expiryTracked,
    shelfLifeDays,
    warrantyTracked,
    warrantyMonths,
    gstRate,
    hsn,
    standardCost,
    salePrice,
    archived,
    minStock,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.category == this.category &&
          other.stockUnit == this.stockUnit &&
          other.tracking == this.tracking &&
          other.expiryTracked == this.expiryTracked &&
          other.shelfLifeDays == this.shelfLifeDays &&
          other.warrantyTracked == this.warrantyTracked &&
          other.warrantyMonths == this.warrantyMonths &&
          other.gstRate == this.gstRate &&
          other.hsn == this.hsn &&
          other.standardCost == this.standardCost &&
          other.salePrice == this.salePrice &&
          other.archived == this.archived &&
          other.minStock == this.minStock);
}

class ItemsCompanion extends UpdateCompanion<ItemRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<ItemKind> kind;
  final Value<String> category;
  final Value<String> stockUnit;
  final Value<Tracking> tracking;
  final Value<bool> expiryTracked;
  final Value<int?> shelfLifeDays;
  final Value<bool> warrantyTracked;
  final Value<int?> warrantyMonths;
  final Value<Rational> gstRate;
  final Value<String> hsn;
  final Value<Rational?> standardCost;
  final Value<Rational?> salePrice;
  final Value<bool> archived;
  final Value<Rational?> minStock;
  const ItemsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.category = const Value.absent(),
    this.stockUnit = const Value.absent(),
    this.tracking = const Value.absent(),
    this.expiryTracked = const Value.absent(),
    this.shelfLifeDays = const Value.absent(),
    this.warrantyTracked = const Value.absent(),
    this.warrantyMonths = const Value.absent(),
    this.gstRate = const Value.absent(),
    this.hsn = const Value.absent(),
    this.standardCost = const Value.absent(),
    this.salePrice = const Value.absent(),
    this.archived = const Value.absent(),
    this.minStock = const Value.absent(),
  });
  ItemsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required ItemKind kind,
    this.category = const Value.absent(),
    required String stockUnit,
    required Tracking tracking,
    this.expiryTracked = const Value.absent(),
    this.shelfLifeDays = const Value.absent(),
    this.warrantyTracked = const Value.absent(),
    this.warrantyMonths = const Value.absent(),
    required Rational gstRate,
    this.hsn = const Value.absent(),
    this.standardCost = const Value.absent(),
    this.salePrice = const Value.absent(),
    this.archived = const Value.absent(),
    this.minStock = const Value.absent(),
  }) : name = Value(name),
       kind = Value(kind),
       stockUnit = Value(stockUnit),
       tracking = Value(tracking),
       gstRate = Value(gstRate);
  static Insertable<ItemRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<String>? category,
    Expression<String>? stockUnit,
    Expression<String>? tracking,
    Expression<bool>? expiryTracked,
    Expression<int>? shelfLifeDays,
    Expression<bool>? warrantyTracked,
    Expression<int>? warrantyMonths,
    Expression<String>? gstRate,
    Expression<String>? hsn,
    Expression<String>? standardCost,
    Expression<String>? salePrice,
    Expression<bool>? archived,
    Expression<String>? minStock,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (category != null) 'category': category,
      if (stockUnit != null) 'stock_unit': stockUnit,
      if (tracking != null) 'tracking': tracking,
      if (expiryTracked != null) 'expiry_tracked': expiryTracked,
      if (shelfLifeDays != null) 'shelf_life_days': shelfLifeDays,
      if (warrantyTracked != null) 'warranty_tracked': warrantyTracked,
      if (warrantyMonths != null) 'warranty_months': warrantyMonths,
      if (gstRate != null) 'gst_rate': gstRate,
      if (hsn != null) 'hsn': hsn,
      if (standardCost != null) 'standard_cost': standardCost,
      if (salePrice != null) 'sale_price': salePrice,
      if (archived != null) 'archived': archived,
      if (minStock != null) 'min_stock': minStock,
    });
  }

  ItemsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<ItemKind>? kind,
    Value<String>? category,
    Value<String>? stockUnit,
    Value<Tracking>? tracking,
    Value<bool>? expiryTracked,
    Value<int?>? shelfLifeDays,
    Value<bool>? warrantyTracked,
    Value<int?>? warrantyMonths,
    Value<Rational>? gstRate,
    Value<String>? hsn,
    Value<Rational?>? standardCost,
    Value<Rational?>? salePrice,
    Value<bool>? archived,
    Value<Rational?>? minStock,
  }) {
    return ItemsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      category: category ?? this.category,
      stockUnit: stockUnit ?? this.stockUnit,
      tracking: tracking ?? this.tracking,
      expiryTracked: expiryTracked ?? this.expiryTracked,
      shelfLifeDays: shelfLifeDays ?? this.shelfLifeDays,
      warrantyTracked: warrantyTracked ?? this.warrantyTracked,
      warrantyMonths: warrantyMonths ?? this.warrantyMonths,
      gstRate: gstRate ?? this.gstRate,
      hsn: hsn ?? this.hsn,
      standardCost: standardCost ?? this.standardCost,
      salePrice: salePrice ?? this.salePrice,
      archived: archived ?? this.archived,
      minStock: minStock ?? this.minStock,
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
    if (kind.present) {
      map['kind'] = Variable<String>($ItemsTable.$converterkind.toSql(kind.value));
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (stockUnit.present) {
      map['stock_unit'] = Variable<String>(stockUnit.value);
    }
    if (tracking.present) {
      map['tracking'] = Variable<String>($ItemsTable.$convertertracking.toSql(tracking.value));
    }
    if (expiryTracked.present) {
      map['expiry_tracked'] = Variable<bool>(expiryTracked.value);
    }
    if (shelfLifeDays.present) {
      map['shelf_life_days'] = Variable<int>(shelfLifeDays.value);
    }
    if (warrantyTracked.present) {
      map['warranty_tracked'] = Variable<bool>(warrantyTracked.value);
    }
    if (warrantyMonths.present) {
      map['warranty_months'] = Variable<int>(warrantyMonths.value);
    }
    if (gstRate.present) {
      map['gst_rate'] = Variable<String>($ItemsTable.$convertergstRate.toSql(gstRate.value));
    }
    if (hsn.present) {
      map['hsn'] = Variable<String>(hsn.value);
    }
    if (standardCost.present) {
      map['standard_cost'] = Variable<String>($ItemsTable.$converterstandardCostn.toSql(standardCost.value));
    }
    if (salePrice.present) {
      map['sale_price'] = Variable<String>($ItemsTable.$convertersalePricen.toSql(salePrice.value));
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (minStock.present) {
      map['min_stock'] = Variable<String>($ItemsTable.$converterminStockn.toSql(minStock.value));
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('category: $category, ')
          ..write('stockUnit: $stockUnit, ')
          ..write('tracking: $tracking, ')
          ..write('expiryTracked: $expiryTracked, ')
          ..write('shelfLifeDays: $shelfLifeDays, ')
          ..write('warrantyTracked: $warrantyTracked, ')
          ..write('warrantyMonths: $warrantyMonths, ')
          ..write('gstRate: $gstRate, ')
          ..write('hsn: $hsn, ')
          ..write('standardCost: $standardCost, ')
          ..write('salePrice: $salePrice, ')
          ..write('archived: $archived, ')
          ..write('minStock: $minStock')
          ..write(')'))
        .toString();
  }
}

class $ItemConversionsTable extends ItemConversions with TableInfo<$ItemConversionsTable, ConversionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ItemConversionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES items (id) ON DELETE CASCADE'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> fromQty = GeneratedColumn<String>(
    'from_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ItemConversionsTable.$converterfromQty);
  static const VerificationMeta _fromUnitMeta = const VerificationMeta('fromUnit');
  @override
  late final GeneratedColumn<String> fromUnit = GeneratedColumn<String>(
    'from_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> toQty = GeneratedColumn<String>(
    'to_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ItemConversionsTable.$convertertoQty);
  static const VerificationMeta _toUnitMeta = const VerificationMeta('toUnit');
  @override
  late final GeneratedColumn<String> toUnit = GeneratedColumn<String>(
    'to_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, itemId, fromQty, fromUnit, toQty, toUnit];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'item_conversions';
  @override
  VerificationContext validateIntegrity(Insertable<ConversionRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('from_unit')) {
      context.handle(_fromUnitMeta, fromUnit.isAcceptableOrUnknown(data['from_unit']!, _fromUnitMeta));
    } else if (isInserting) {
      context.missing(_fromUnitMeta);
    }
    if (data.containsKey('to_unit')) {
      context.handle(_toUnitMeta, toUnit.isAcceptableOrUnknown(data['to_unit']!, _toUnitMeta));
    } else if (isInserting) {
      context.missing(_toUnitMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConversionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConversionRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      itemId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}item_id'])!,
      fromQty: $ItemConversionsTable.$converterfromQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}from_qty'])!,
      ),
      fromUnit: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}from_unit'])!,
      toQty: $ItemConversionsTable.$convertertoQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}to_qty'])!,
      ),
      toUnit: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}to_unit'])!,
    );
  }

  @override
  $ItemConversionsTable createAlias(String alias) {
    return $ItemConversionsTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converterfromQty = _r;
  static TypeConverter<Rational, String> $convertertoQty = _r;
}

class ConversionRow extends DataClass implements Insertable<ConversionRow> {
  final int id;
  final int itemId;
  final Rational fromQty;
  final String fromUnit;
  final Rational toQty;
  final String toUnit;
  const ConversionRow({
    required this.id,
    required this.itemId,
    required this.fromQty,
    required this.fromUnit,
    required this.toQty,
    required this.toUnit,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['item_id'] = Variable<int>(itemId);
    {
      map['from_qty'] = Variable<String>($ItemConversionsTable.$converterfromQty.toSql(fromQty));
    }
    map['from_unit'] = Variable<String>(fromUnit);
    {
      map['to_qty'] = Variable<String>($ItemConversionsTable.$convertertoQty.toSql(toQty));
    }
    map['to_unit'] = Variable<String>(toUnit);
    return map;
  }

  ItemConversionsCompanion toCompanion(bool nullToAbsent) {
    return ItemConversionsCompanion(
      id: Value(id),
      itemId: Value(itemId),
      fromQty: Value(fromQty),
      fromUnit: Value(fromUnit),
      toQty: Value(toQty),
      toUnit: Value(toUnit),
    );
  }

  factory ConversionRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConversionRow(
      id: serializer.fromJson<int>(json['id']),
      itemId: serializer.fromJson<int>(json['itemId']),
      fromQty: serializer.fromJson<Rational>(json['fromQty']),
      fromUnit: serializer.fromJson<String>(json['fromUnit']),
      toQty: serializer.fromJson<Rational>(json['toQty']),
      toUnit: serializer.fromJson<String>(json['toUnit']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'itemId': serializer.toJson<int>(itemId),
      'fromQty': serializer.toJson<Rational>(fromQty),
      'fromUnit': serializer.toJson<String>(fromUnit),
      'toQty': serializer.toJson<Rational>(toQty),
      'toUnit': serializer.toJson<String>(toUnit),
    };
  }

  ConversionRow copyWith({
    int? id,
    int? itemId,
    Rational? fromQty,
    String? fromUnit,
    Rational? toQty,
    String? toUnit,
  }) => ConversionRow(
    id: id ?? this.id,
    itemId: itemId ?? this.itemId,
    fromQty: fromQty ?? this.fromQty,
    fromUnit: fromUnit ?? this.fromUnit,
    toQty: toQty ?? this.toQty,
    toUnit: toUnit ?? this.toUnit,
  );
  ConversionRow copyWithCompanion(ItemConversionsCompanion data) {
    return ConversionRow(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      fromQty: data.fromQty.present ? data.fromQty.value : this.fromQty,
      fromUnit: data.fromUnit.present ? data.fromUnit.value : this.fromUnit,
      toQty: data.toQty.present ? data.toQty.value : this.toQty,
      toUnit: data.toUnit.present ? data.toUnit.value : this.toUnit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConversionRow(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('fromQty: $fromQty, ')
          ..write('fromUnit: $fromUnit, ')
          ..write('toQty: $toQty, ')
          ..write('toUnit: $toUnit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, itemId, fromQty, fromUnit, toQty, toUnit);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConversionRow &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.fromQty == this.fromQty &&
          other.fromUnit == this.fromUnit &&
          other.toQty == this.toQty &&
          other.toUnit == this.toUnit);
}

class ItemConversionsCompanion extends UpdateCompanion<ConversionRow> {
  final Value<int> id;
  final Value<int> itemId;
  final Value<Rational> fromQty;
  final Value<String> fromUnit;
  final Value<Rational> toQty;
  final Value<String> toUnit;
  const ItemConversionsCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.fromQty = const Value.absent(),
    this.fromUnit = const Value.absent(),
    this.toQty = const Value.absent(),
    this.toUnit = const Value.absent(),
  });
  ItemConversionsCompanion.insert({
    this.id = const Value.absent(),
    required int itemId,
    required Rational fromQty,
    required String fromUnit,
    required Rational toQty,
    required String toUnit,
  }) : itemId = Value(itemId),
       fromQty = Value(fromQty),
       fromUnit = Value(fromUnit),
       toQty = Value(toQty),
       toUnit = Value(toUnit);
  static Insertable<ConversionRow> custom({
    Expression<int>? id,
    Expression<int>? itemId,
    Expression<String>? fromQty,
    Expression<String>? fromUnit,
    Expression<String>? toQty,
    Expression<String>? toUnit,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (fromQty != null) 'from_qty': fromQty,
      if (fromUnit != null) 'from_unit': fromUnit,
      if (toQty != null) 'to_qty': toQty,
      if (toUnit != null) 'to_unit': toUnit,
    });
  }

  ItemConversionsCompanion copyWith({
    Value<int>? id,
    Value<int>? itemId,
    Value<Rational>? fromQty,
    Value<String>? fromUnit,
    Value<Rational>? toQty,
    Value<String>? toUnit,
  }) {
    return ItemConversionsCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      fromQty: fromQty ?? this.fromQty,
      fromUnit: fromUnit ?? this.fromUnit,
      toQty: toQty ?? this.toQty,
      toUnit: toUnit ?? this.toUnit,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (fromQty.present) {
      map['from_qty'] = Variable<String>($ItemConversionsTable.$converterfromQty.toSql(fromQty.value));
    }
    if (fromUnit.present) {
      map['from_unit'] = Variable<String>(fromUnit.value);
    }
    if (toQty.present) {
      map['to_qty'] = Variable<String>($ItemConversionsTable.$convertertoQty.toSql(toQty.value));
    }
    if (toUnit.present) {
      map['to_unit'] = Variable<String>(toUnit.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemConversionsCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('fromQty: $fromQty, ')
          ..write('fromUnit: $fromUnit, ')
          ..write('toQty: $toQty, ')
          ..write('toUnit: $toUnit')
          ..write(')'))
        .toString();
  }
}

class $SuppliersTable extends Suppliers with TableInfo<$SuppliersTable, SupplierRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SuppliersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 120),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _gstinMeta = const VerificationMeta('gstin');
  @override
  late final GeneratedColumn<String> gstin = GeneratedColumn<String>(
    'gstin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stateCodeMeta = const VerificationMeta('stateCode');
  @override
  late final GeneratedColumn<String> stateCode = GeneratedColumn<String>(
    'state_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _leadDaysMeta = const VerificationMeta('leadDays');
  @override
  late final GeneratedColumn<int> leadDays = GeneratedColumn<int>(
    'lead_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta('archived');
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("archived" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> openingDue = GeneratedColumn<String>(
    'opening_due',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0'),
  ).withConverter<Rational>($SuppliersTable.$converteropeningDue);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    phone,
    gstin,
    stateCode,
    address,
    leadDays,
    notes,
    archived,
    openingDue,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'suppliers';
  @override
  VerificationContext validateIntegrity(Insertable<SupplierRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(_phoneMeta, phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta));
    }
    if (data.containsKey('gstin')) {
      context.handle(_gstinMeta, gstin.isAcceptableOrUnknown(data['gstin']!, _gstinMeta));
    }
    if (data.containsKey('state_code')) {
      context.handle(_stateCodeMeta, stateCode.isAcceptableOrUnknown(data['state_code']!, _stateCodeMeta));
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta, address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    if (data.containsKey('lead_days')) {
      context.handle(_leadDaysMeta, leadDays.isAcceptableOrUnknown(data['lead_days']!, _leadDaysMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('archived')) {
      context.handle(_archivedMeta, archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SupplierRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SupplierRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      phone: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}phone'])!,
      gstin: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gstin']),
      stateCode: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}state_code']),
      address: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}address'])!,
      leadDays: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}lead_days'])!,
      notes: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      archived: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}archived'])!,
      openingDue: $SuppliersTable.$converteropeningDue.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}opening_due'])!,
      ),
    );
  }

  @override
  $SuppliersTable createAlias(String alias) {
    return $SuppliersTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converteropeningDue = _r;
}

class SupplierRow extends DataClass implements Insertable<SupplierRow> {
  final int id;
  final String name;
  final String phone;
  final String? gstin;
  final String? stateCode;
  final String address;
  final int leadDays;
  final String notes;
  final bool archived;

  /// What the business owed this supplier before using Rieki (schema v12).
  final Rational openingDue;
  const SupplierRow({
    required this.id,
    required this.name,
    required this.phone,
    this.gstin,
    this.stateCode,
    required this.address,
    required this.leadDays,
    required this.notes,
    required this.archived,
    required this.openingDue,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['phone'] = Variable<String>(phone);
    if (!nullToAbsent || gstin != null) {
      map['gstin'] = Variable<String>(gstin);
    }
    if (!nullToAbsent || stateCode != null) {
      map['state_code'] = Variable<String>(stateCode);
    }
    map['address'] = Variable<String>(address);
    map['lead_days'] = Variable<int>(leadDays);
    map['notes'] = Variable<String>(notes);
    map['archived'] = Variable<bool>(archived);
    {
      map['opening_due'] = Variable<String>($SuppliersTable.$converteropeningDue.toSql(openingDue));
    }
    return map;
  }

  SuppliersCompanion toCompanion(bool nullToAbsent) {
    return SuppliersCompanion(
      id: Value(id),
      name: Value(name),
      phone: Value(phone),
      gstin: gstin == null && nullToAbsent ? const Value.absent() : Value(gstin),
      stateCode: stateCode == null && nullToAbsent ? const Value.absent() : Value(stateCode),
      address: Value(address),
      leadDays: Value(leadDays),
      notes: Value(notes),
      archived: Value(archived),
      openingDue: Value(openingDue),
    );
  }

  factory SupplierRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SupplierRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String>(json['phone']),
      gstin: serializer.fromJson<String?>(json['gstin']),
      stateCode: serializer.fromJson<String?>(json['stateCode']),
      address: serializer.fromJson<String>(json['address']),
      leadDays: serializer.fromJson<int>(json['leadDays']),
      notes: serializer.fromJson<String>(json['notes']),
      archived: serializer.fromJson<bool>(json['archived']),
      openingDue: serializer.fromJson<Rational>(json['openingDue']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String>(phone),
      'gstin': serializer.toJson<String?>(gstin),
      'stateCode': serializer.toJson<String?>(stateCode),
      'address': serializer.toJson<String>(address),
      'leadDays': serializer.toJson<int>(leadDays),
      'notes': serializer.toJson<String>(notes),
      'archived': serializer.toJson<bool>(archived),
      'openingDue': serializer.toJson<Rational>(openingDue),
    };
  }

  SupplierRow copyWith({
    int? id,
    String? name,
    String? phone,
    Value<String?> gstin = const Value.absent(),
    Value<String?> stateCode = const Value.absent(),
    String? address,
    int? leadDays,
    String? notes,
    bool? archived,
    Rational? openingDue,
  }) => SupplierRow(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    gstin: gstin.present ? gstin.value : this.gstin,
    stateCode: stateCode.present ? stateCode.value : this.stateCode,
    address: address ?? this.address,
    leadDays: leadDays ?? this.leadDays,
    notes: notes ?? this.notes,
    archived: archived ?? this.archived,
    openingDue: openingDue ?? this.openingDue,
  );
  SupplierRow copyWithCompanion(SuppliersCompanion data) {
    return SupplierRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      gstin: data.gstin.present ? data.gstin.value : this.gstin,
      stateCode: data.stateCode.present ? data.stateCode.value : this.stateCode,
      address: data.address.present ? data.address.value : this.address,
      leadDays: data.leadDays.present ? data.leadDays.value : this.leadDays,
      notes: data.notes.present ? data.notes.value : this.notes,
      archived: data.archived.present ? data.archived.value : this.archived,
      openingDue: data.openingDue.present ? data.openingDue.value : this.openingDue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SupplierRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('gstin: $gstin, ')
          ..write('stateCode: $stateCode, ')
          ..write('address: $address, ')
          ..write('leadDays: $leadDays, ')
          ..write('notes: $notes, ')
          ..write('archived: $archived, ')
          ..write('openingDue: $openingDue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, phone, gstin, stateCode, address, leadDays, notes, archived, openingDue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SupplierRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.gstin == this.gstin &&
          other.stateCode == this.stateCode &&
          other.address == this.address &&
          other.leadDays == this.leadDays &&
          other.notes == this.notes &&
          other.archived == this.archived &&
          other.openingDue == this.openingDue);
}

class SuppliersCompanion extends UpdateCompanion<SupplierRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> phone;
  final Value<String?> gstin;
  final Value<String?> stateCode;
  final Value<String> address;
  final Value<int> leadDays;
  final Value<String> notes;
  final Value<bool> archived;
  final Value<Rational> openingDue;
  const SuppliersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.gstin = const Value.absent(),
    this.stateCode = const Value.absent(),
    this.address = const Value.absent(),
    this.leadDays = const Value.absent(),
    this.notes = const Value.absent(),
    this.archived = const Value.absent(),
    this.openingDue = const Value.absent(),
  });
  SuppliersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.phone = const Value.absent(),
    this.gstin = const Value.absent(),
    this.stateCode = const Value.absent(),
    this.address = const Value.absent(),
    this.leadDays = const Value.absent(),
    this.notes = const Value.absent(),
    this.archived = const Value.absent(),
    this.openingDue = const Value.absent(),
  }) : name = Value(name);
  static Insertable<SupplierRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? gstin,
    Expression<String>? stateCode,
    Expression<String>? address,
    Expression<int>? leadDays,
    Expression<String>? notes,
    Expression<bool>? archived,
    Expression<String>? openingDue,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (gstin != null) 'gstin': gstin,
      if (stateCode != null) 'state_code': stateCode,
      if (address != null) 'address': address,
      if (leadDays != null) 'lead_days': leadDays,
      if (notes != null) 'notes': notes,
      if (archived != null) 'archived': archived,
      if (openingDue != null) 'opening_due': openingDue,
    });
  }

  SuppliersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? phone,
    Value<String?>? gstin,
    Value<String?>? stateCode,
    Value<String>? address,
    Value<int>? leadDays,
    Value<String>? notes,
    Value<bool>? archived,
    Value<Rational>? openingDue,
  }) {
    return SuppliersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      gstin: gstin ?? this.gstin,
      stateCode: stateCode ?? this.stateCode,
      address: address ?? this.address,
      leadDays: leadDays ?? this.leadDays,
      notes: notes ?? this.notes,
      archived: archived ?? this.archived,
      openingDue: openingDue ?? this.openingDue,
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
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (gstin.present) {
      map['gstin'] = Variable<String>(gstin.value);
    }
    if (stateCode.present) {
      map['state_code'] = Variable<String>(stateCode.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (leadDays.present) {
      map['lead_days'] = Variable<int>(leadDays.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (openingDue.present) {
      map['opening_due'] = Variable<String>($SuppliersTable.$converteropeningDue.toSql(openingDue.value));
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SuppliersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('gstin: $gstin, ')
          ..write('stateCode: $stateCode, ')
          ..write('address: $address, ')
          ..write('leadDays: $leadDays, ')
          ..write('notes: $notes, ')
          ..write('archived: $archived, ')
          ..write('openingDue: $openingDue')
          ..write(')'))
        .toString();
  }
}

class $FormulasTable extends Formulas with TableInfo<$FormulasTable, FormulaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FormulasTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _outputItemIdMeta = const VerificationMeta('outputItemId');
  @override
  late final GeneratedColumn<int> outputItemId = GeneratedColumn<int>(
    'output_item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE REFERENCES items (id) ON DELETE CASCADE'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> outputQty = GeneratedColumn<String>(
    'output_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($FormulasTable.$converteroutputQty);
  static const VerificationMeta _outputUnitMeta = const VerificationMeta('outputUnit');
  @override
  late final GeneratedColumn<String> outputUnit = GeneratedColumn<String>(
    'output_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> overheadPerUnit = GeneratedColumn<String>(
    'overhead_per_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0'),
  ).withConverter<Rational>($FormulasTable.$converteroverheadPerUnit);
  @override
  late final GeneratedColumnWithTypeConverter<OutputMode, String> outputMode = GeneratedColumn<String>(
    'output_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(OutputMode.weighed.name),
  ).withConverter<OutputMode>($FormulasTable.$converteroutputMode);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> yieldPct = GeneratedColumn<String>(
    'yield_pct',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('100'),
  ).withConverter<Rational>($FormulasTable.$converteryieldPct);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    outputItemId,
    outputQty,
    outputUnit,
    overheadPerUnit,
    outputMode,
    yieldPct,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'formulas';
  @override
  VerificationContext validateIntegrity(Insertable<FormulaRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('output_item_id')) {
      context.handle(_outputItemIdMeta, outputItemId.isAcceptableOrUnknown(data['output_item_id']!, _outputItemIdMeta));
    } else if (isInserting) {
      context.missing(_outputItemIdMeta);
    }
    if (data.containsKey('output_unit')) {
      context.handle(_outputUnitMeta, outputUnit.isAcceptableOrUnknown(data['output_unit']!, _outputUnitMeta));
    } else if (isInserting) {
      context.missing(_outputUnitMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FormulaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FormulaRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      outputItemId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}output_item_id'])!,
      outputQty: $FormulasTable.$converteroutputQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}output_qty'])!,
      ),
      outputUnit: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}output_unit'])!,
      overheadPerUnit: $FormulasTable.$converteroverheadPerUnit.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}overhead_per_unit'])!,
      ),
      outputMode: $FormulasTable.$converteroutputMode.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}output_mode'])!,
      ),
      yieldPct: $FormulasTable.$converteryieldPct.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}yield_pct'])!,
      ),
    );
  }

  @override
  $FormulasTable createAlias(String alias) {
    return $FormulasTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converteroutputQty = _r;
  static TypeConverter<Rational, String> $converteroverheadPerUnit = _r;
  static JsonTypeConverter2<OutputMode, String, String> $converteroutputMode = const EnumNameConverter<OutputMode>(
    OutputMode.values,
  );
  static TypeConverter<Rational, String> $converteryieldPct = _r;
}

class FormulaRow extends DataClass implements Insertable<FormulaRow> {
  final int id;
  final int outputItemId;
  final Rational outputQty;
  final String outputUnit;
  final Rational overheadPerUnit;

  /// How the batch output is decided (schema v2).
  final OutputMode outputMode;

  /// Used when outputMode = fromIngredients. 100 = no process loss.
  final Rational yieldPct;
  const FormulaRow({
    required this.id,
    required this.outputItemId,
    required this.outputQty,
    required this.outputUnit,
    required this.overheadPerUnit,
    required this.outputMode,
    required this.yieldPct,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['output_item_id'] = Variable<int>(outputItemId);
    {
      map['output_qty'] = Variable<String>($FormulasTable.$converteroutputQty.toSql(outputQty));
    }
    map['output_unit'] = Variable<String>(outputUnit);
    {
      map['overhead_per_unit'] = Variable<String>($FormulasTable.$converteroverheadPerUnit.toSql(overheadPerUnit));
    }
    {
      map['output_mode'] = Variable<String>($FormulasTable.$converteroutputMode.toSql(outputMode));
    }
    {
      map['yield_pct'] = Variable<String>($FormulasTable.$converteryieldPct.toSql(yieldPct));
    }
    return map;
  }

  FormulasCompanion toCompanion(bool nullToAbsent) {
    return FormulasCompanion(
      id: Value(id),
      outputItemId: Value(outputItemId),
      outputQty: Value(outputQty),
      outputUnit: Value(outputUnit),
      overheadPerUnit: Value(overheadPerUnit),
      outputMode: Value(outputMode),
      yieldPct: Value(yieldPct),
    );
  }

  factory FormulaRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FormulaRow(
      id: serializer.fromJson<int>(json['id']),
      outputItemId: serializer.fromJson<int>(json['outputItemId']),
      outputQty: serializer.fromJson<Rational>(json['outputQty']),
      outputUnit: serializer.fromJson<String>(json['outputUnit']),
      overheadPerUnit: serializer.fromJson<Rational>(json['overheadPerUnit']),
      outputMode: $FormulasTable.$converteroutputMode.fromJson(serializer.fromJson<String>(json['outputMode'])),
      yieldPct: serializer.fromJson<Rational>(json['yieldPct']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'outputItemId': serializer.toJson<int>(outputItemId),
      'outputQty': serializer.toJson<Rational>(outputQty),
      'outputUnit': serializer.toJson<String>(outputUnit),
      'overheadPerUnit': serializer.toJson<Rational>(overheadPerUnit),
      'outputMode': serializer.toJson<String>($FormulasTable.$converteroutputMode.toJson(outputMode)),
      'yieldPct': serializer.toJson<Rational>(yieldPct),
    };
  }

  FormulaRow copyWith({
    int? id,
    int? outputItemId,
    Rational? outputQty,
    String? outputUnit,
    Rational? overheadPerUnit,
    OutputMode? outputMode,
    Rational? yieldPct,
  }) => FormulaRow(
    id: id ?? this.id,
    outputItemId: outputItemId ?? this.outputItemId,
    outputQty: outputQty ?? this.outputQty,
    outputUnit: outputUnit ?? this.outputUnit,
    overheadPerUnit: overheadPerUnit ?? this.overheadPerUnit,
    outputMode: outputMode ?? this.outputMode,
    yieldPct: yieldPct ?? this.yieldPct,
  );
  FormulaRow copyWithCompanion(FormulasCompanion data) {
    return FormulaRow(
      id: data.id.present ? data.id.value : this.id,
      outputItemId: data.outputItemId.present ? data.outputItemId.value : this.outputItemId,
      outputQty: data.outputQty.present ? data.outputQty.value : this.outputQty,
      outputUnit: data.outputUnit.present ? data.outputUnit.value : this.outputUnit,
      overheadPerUnit: data.overheadPerUnit.present ? data.overheadPerUnit.value : this.overheadPerUnit,
      outputMode: data.outputMode.present ? data.outputMode.value : this.outputMode,
      yieldPct: data.yieldPct.present ? data.yieldPct.value : this.yieldPct,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FormulaRow(')
          ..write('id: $id, ')
          ..write('outputItemId: $outputItemId, ')
          ..write('outputQty: $outputQty, ')
          ..write('outputUnit: $outputUnit, ')
          ..write('overheadPerUnit: $overheadPerUnit, ')
          ..write('outputMode: $outputMode, ')
          ..write('yieldPct: $yieldPct')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, outputItemId, outputQty, outputUnit, overheadPerUnit, outputMode, yieldPct);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FormulaRow &&
          other.id == this.id &&
          other.outputItemId == this.outputItemId &&
          other.outputQty == this.outputQty &&
          other.outputUnit == this.outputUnit &&
          other.overheadPerUnit == this.overheadPerUnit &&
          other.outputMode == this.outputMode &&
          other.yieldPct == this.yieldPct);
}

class FormulasCompanion extends UpdateCompanion<FormulaRow> {
  final Value<int> id;
  final Value<int> outputItemId;
  final Value<Rational> outputQty;
  final Value<String> outputUnit;
  final Value<Rational> overheadPerUnit;
  final Value<OutputMode> outputMode;
  final Value<Rational> yieldPct;
  const FormulasCompanion({
    this.id = const Value.absent(),
    this.outputItemId = const Value.absent(),
    this.outputQty = const Value.absent(),
    this.outputUnit = const Value.absent(),
    this.overheadPerUnit = const Value.absent(),
    this.outputMode = const Value.absent(),
    this.yieldPct = const Value.absent(),
  });
  FormulasCompanion.insert({
    this.id = const Value.absent(),
    required int outputItemId,
    required Rational outputQty,
    required String outputUnit,
    this.overheadPerUnit = const Value.absent(),
    this.outputMode = const Value.absent(),
    this.yieldPct = const Value.absent(),
  }) : outputItemId = Value(outputItemId),
       outputQty = Value(outputQty),
       outputUnit = Value(outputUnit);
  static Insertable<FormulaRow> custom({
    Expression<int>? id,
    Expression<int>? outputItemId,
    Expression<String>? outputQty,
    Expression<String>? outputUnit,
    Expression<String>? overheadPerUnit,
    Expression<String>? outputMode,
    Expression<String>? yieldPct,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (outputItemId != null) 'output_item_id': outputItemId,
      if (outputQty != null) 'output_qty': outputQty,
      if (outputUnit != null) 'output_unit': outputUnit,
      if (overheadPerUnit != null) 'overhead_per_unit': overheadPerUnit,
      if (outputMode != null) 'output_mode': outputMode,
      if (yieldPct != null) 'yield_pct': yieldPct,
    });
  }

  FormulasCompanion copyWith({
    Value<int>? id,
    Value<int>? outputItemId,
    Value<Rational>? outputQty,
    Value<String>? outputUnit,
    Value<Rational>? overheadPerUnit,
    Value<OutputMode>? outputMode,
    Value<Rational>? yieldPct,
  }) {
    return FormulasCompanion(
      id: id ?? this.id,
      outputItemId: outputItemId ?? this.outputItemId,
      outputQty: outputQty ?? this.outputQty,
      outputUnit: outputUnit ?? this.outputUnit,
      overheadPerUnit: overheadPerUnit ?? this.overheadPerUnit,
      outputMode: outputMode ?? this.outputMode,
      yieldPct: yieldPct ?? this.yieldPct,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (outputItemId.present) {
      map['output_item_id'] = Variable<int>(outputItemId.value);
    }
    if (outputQty.present) {
      map['output_qty'] = Variable<String>($FormulasTable.$converteroutputQty.toSql(outputQty.value));
    }
    if (outputUnit.present) {
      map['output_unit'] = Variable<String>(outputUnit.value);
    }
    if (overheadPerUnit.present) {
      map['overhead_per_unit'] = Variable<String>(
        $FormulasTable.$converteroverheadPerUnit.toSql(overheadPerUnit.value),
      );
    }
    if (outputMode.present) {
      map['output_mode'] = Variable<String>($FormulasTable.$converteroutputMode.toSql(outputMode.value));
    }
    if (yieldPct.present) {
      map['yield_pct'] = Variable<String>($FormulasTable.$converteryieldPct.toSql(yieldPct.value));
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FormulasCompanion(')
          ..write('id: $id, ')
          ..write('outputItemId: $outputItemId, ')
          ..write('outputQty: $outputQty, ')
          ..write('outputUnit: $outputUnit, ')
          ..write('overheadPerUnit: $overheadPerUnit, ')
          ..write('outputMode: $outputMode, ')
          ..write('yieldPct: $yieldPct')
          ..write(')'))
        .toString();
  }
}

class $FormulaLinesTable extends FormulaLines with TableInfo<$FormulaLinesTable, FormulaLineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FormulaLinesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _formulaIdMeta = const VerificationMeta('formulaId');
  @override
  late final GeneratedColumn<int> formulaId = GeneratedColumn<int>(
    'formula_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES formulas (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES items (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> qty = GeneratedColumn<String>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($FormulaLinesTable.$converterqty);
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> wastagePct = GeneratedColumn<String>(
    'wastage_pct',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0'),
  ).withConverter<Rational>($FormulaLinesTable.$converterwastagePct);
  @override
  List<GeneratedColumn> get $columns => [id, formulaId, sortOrder, itemId, qty, unit, wastagePct];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'formula_lines';
  @override
  VerificationContext validateIntegrity(Insertable<FormulaLineRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('formula_id')) {
      context.handle(_formulaIdMeta, formulaId.isAcceptableOrUnknown(data['formula_id']!, _formulaIdMeta));
    } else if (isInserting) {
      context.missing(_formulaIdMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta, sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(_unitMeta, unit.isAcceptableOrUnknown(data['unit']!, _unitMeta));
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FormulaLineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FormulaLineRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      formulaId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}formula_id'])!,
      sortOrder: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      itemId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}item_id'])!,
      qty: $FormulaLinesTable.$converterqty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}qty'])!,
      ),
      unit: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}unit'])!,
      wastagePct: $FormulaLinesTable.$converterwastagePct.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}wastage_pct'])!,
      ),
    );
  }

  @override
  $FormulaLinesTable createAlias(String alias) {
    return $FormulaLinesTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converterqty = _r;
  static TypeConverter<Rational, String> $converterwastagePct = _r;
}

class FormulaLineRow extends DataClass implements Insertable<FormulaLineRow> {
  final int id;
  final int formulaId;
  final int sortOrder;
  final int itemId;
  final Rational qty;
  final String unit;
  final Rational wastagePct;
  const FormulaLineRow({
    required this.id,
    required this.formulaId,
    required this.sortOrder,
    required this.itemId,
    required this.qty,
    required this.unit,
    required this.wastagePct,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['formula_id'] = Variable<int>(formulaId);
    map['sort_order'] = Variable<int>(sortOrder);
    map['item_id'] = Variable<int>(itemId);
    {
      map['qty'] = Variable<String>($FormulaLinesTable.$converterqty.toSql(qty));
    }
    map['unit'] = Variable<String>(unit);
    {
      map['wastage_pct'] = Variable<String>($FormulaLinesTable.$converterwastagePct.toSql(wastagePct));
    }
    return map;
  }

  FormulaLinesCompanion toCompanion(bool nullToAbsent) {
    return FormulaLinesCompanion(
      id: Value(id),
      formulaId: Value(formulaId),
      sortOrder: Value(sortOrder),
      itemId: Value(itemId),
      qty: Value(qty),
      unit: Value(unit),
      wastagePct: Value(wastagePct),
    );
  }

  factory FormulaLineRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FormulaLineRow(
      id: serializer.fromJson<int>(json['id']),
      formulaId: serializer.fromJson<int>(json['formulaId']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      itemId: serializer.fromJson<int>(json['itemId']),
      qty: serializer.fromJson<Rational>(json['qty']),
      unit: serializer.fromJson<String>(json['unit']),
      wastagePct: serializer.fromJson<Rational>(json['wastagePct']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'formulaId': serializer.toJson<int>(formulaId),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'itemId': serializer.toJson<int>(itemId),
      'qty': serializer.toJson<Rational>(qty),
      'unit': serializer.toJson<String>(unit),
      'wastagePct': serializer.toJson<Rational>(wastagePct),
    };
  }

  FormulaLineRow copyWith({
    int? id,
    int? formulaId,
    int? sortOrder,
    int? itemId,
    Rational? qty,
    String? unit,
    Rational? wastagePct,
  }) => FormulaLineRow(
    id: id ?? this.id,
    formulaId: formulaId ?? this.formulaId,
    sortOrder: sortOrder ?? this.sortOrder,
    itemId: itemId ?? this.itemId,
    qty: qty ?? this.qty,
    unit: unit ?? this.unit,
    wastagePct: wastagePct ?? this.wastagePct,
  );
  FormulaLineRow copyWithCompanion(FormulaLinesCompanion data) {
    return FormulaLineRow(
      id: data.id.present ? data.id.value : this.id,
      formulaId: data.formulaId.present ? data.formulaId.value : this.formulaId,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      qty: data.qty.present ? data.qty.value : this.qty,
      unit: data.unit.present ? data.unit.value : this.unit,
      wastagePct: data.wastagePct.present ? data.wastagePct.value : this.wastagePct,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FormulaLineRow(')
          ..write('id: $id, ')
          ..write('formulaId: $formulaId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('itemId: $itemId, ')
          ..write('qty: $qty, ')
          ..write('unit: $unit, ')
          ..write('wastagePct: $wastagePct')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, formulaId, sortOrder, itemId, qty, unit, wastagePct);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FormulaLineRow &&
          other.id == this.id &&
          other.formulaId == this.formulaId &&
          other.sortOrder == this.sortOrder &&
          other.itemId == this.itemId &&
          other.qty == this.qty &&
          other.unit == this.unit &&
          other.wastagePct == this.wastagePct);
}

class FormulaLinesCompanion extends UpdateCompanion<FormulaLineRow> {
  final Value<int> id;
  final Value<int> formulaId;
  final Value<int> sortOrder;
  final Value<int> itemId;
  final Value<Rational> qty;
  final Value<String> unit;
  final Value<Rational> wastagePct;
  const FormulaLinesCompanion({
    this.id = const Value.absent(),
    this.formulaId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.itemId = const Value.absent(),
    this.qty = const Value.absent(),
    this.unit = const Value.absent(),
    this.wastagePct = const Value.absent(),
  });
  FormulaLinesCompanion.insert({
    this.id = const Value.absent(),
    required int formulaId,
    required int sortOrder,
    required int itemId,
    required Rational qty,
    required String unit,
    this.wastagePct = const Value.absent(),
  }) : formulaId = Value(formulaId),
       sortOrder = Value(sortOrder),
       itemId = Value(itemId),
       qty = Value(qty),
       unit = Value(unit);
  static Insertable<FormulaLineRow> custom({
    Expression<int>? id,
    Expression<int>? formulaId,
    Expression<int>? sortOrder,
    Expression<int>? itemId,
    Expression<String>? qty,
    Expression<String>? unit,
    Expression<String>? wastagePct,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (formulaId != null) 'formula_id': formulaId,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (itemId != null) 'item_id': itemId,
      if (qty != null) 'qty': qty,
      if (unit != null) 'unit': unit,
      if (wastagePct != null) 'wastage_pct': wastagePct,
    });
  }

  FormulaLinesCompanion copyWith({
    Value<int>? id,
    Value<int>? formulaId,
    Value<int>? sortOrder,
    Value<int>? itemId,
    Value<Rational>? qty,
    Value<String>? unit,
    Value<Rational>? wastagePct,
  }) {
    return FormulaLinesCompanion(
      id: id ?? this.id,
      formulaId: formulaId ?? this.formulaId,
      sortOrder: sortOrder ?? this.sortOrder,
      itemId: itemId ?? this.itemId,
      qty: qty ?? this.qty,
      unit: unit ?? this.unit,
      wastagePct: wastagePct ?? this.wastagePct,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (formulaId.present) {
      map['formula_id'] = Variable<int>(formulaId.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (qty.present) {
      map['qty'] = Variable<String>($FormulaLinesTable.$converterqty.toSql(qty.value));
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (wastagePct.present) {
      map['wastage_pct'] = Variable<String>($FormulaLinesTable.$converterwastagePct.toSql(wastagePct.value));
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FormulaLinesCompanion(')
          ..write('id: $id, ')
          ..write('formulaId: $formulaId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('itemId: $itemId, ')
          ..write('qty: $qty, ')
          ..write('unit: $unit, ')
          ..write('wastagePct: $wastagePct')
          ..write(')'))
        .toString();
  }
}

class $FormulaDirectCostsTable extends FormulaDirectCosts with TableInfo<$FormulaDirectCostsTable, DirectCostRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FormulaDirectCostsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _formulaIdMeta = const VerificationMeta('formulaId');
  @override
  late final GeneratedColumn<int> formulaId = GeneratedColumn<int>(
    'formula_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES formulas (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> amount = GeneratedColumn<String>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($FormulaDirectCostsTable.$converteramount);
  static const VerificationMeta _perUnitMeta = const VerificationMeta('perUnit');
  @override
  late final GeneratedColumn<bool> perUnit = GeneratedColumn<bool>(
    'per_unit',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("per_unit" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, formulaId, sortOrder, name, amount, perUnit];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'formula_direct_costs';
  @override
  VerificationContext validateIntegrity(Insertable<DirectCostRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('formula_id')) {
      context.handle(_formulaIdMeta, formulaId.isAcceptableOrUnknown(data['formula_id']!, _formulaIdMeta));
    } else if (isInserting) {
      context.missing(_formulaIdMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta, sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('per_unit')) {
      context.handle(_perUnitMeta, perUnit.isAcceptableOrUnknown(data['per_unit']!, _perUnitMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DirectCostRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DirectCostRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      formulaId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}formula_id'])!,
      sortOrder: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      amount: $FormulaDirectCostsTable.$converteramount.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}amount'])!,
      ),
      perUnit: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}per_unit'])!,
    );
  }

  @override
  $FormulaDirectCostsTable createAlias(String alias) {
    return $FormulaDirectCostsTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converteramount = _r;
}

class DirectCostRow extends DataClass implements Insertable<DirectCostRow> {
  final int id;
  final int formulaId;
  final int sortOrder;
  final String name;
  final Rational amount;
  final bool perUnit;
  const DirectCostRow({
    required this.id,
    required this.formulaId,
    required this.sortOrder,
    required this.name,
    required this.amount,
    required this.perUnit,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['formula_id'] = Variable<int>(formulaId);
    map['sort_order'] = Variable<int>(sortOrder);
    map['name'] = Variable<String>(name);
    {
      map['amount'] = Variable<String>($FormulaDirectCostsTable.$converteramount.toSql(amount));
    }
    map['per_unit'] = Variable<bool>(perUnit);
    return map;
  }

  FormulaDirectCostsCompanion toCompanion(bool nullToAbsent) {
    return FormulaDirectCostsCompanion(
      id: Value(id),
      formulaId: Value(formulaId),
      sortOrder: Value(sortOrder),
      name: Value(name),
      amount: Value(amount),
      perUnit: Value(perUnit),
    );
  }

  factory DirectCostRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DirectCostRow(
      id: serializer.fromJson<int>(json['id']),
      formulaId: serializer.fromJson<int>(json['formulaId']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      name: serializer.fromJson<String>(json['name']),
      amount: serializer.fromJson<Rational>(json['amount']),
      perUnit: serializer.fromJson<bool>(json['perUnit']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'formulaId': serializer.toJson<int>(formulaId),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'name': serializer.toJson<String>(name),
      'amount': serializer.toJson<Rational>(amount),
      'perUnit': serializer.toJson<bool>(perUnit),
    };
  }

  DirectCostRow copyWith({int? id, int? formulaId, int? sortOrder, String? name, Rational? amount, bool? perUnit}) =>
      DirectCostRow(
        id: id ?? this.id,
        formulaId: formulaId ?? this.formulaId,
        sortOrder: sortOrder ?? this.sortOrder,
        name: name ?? this.name,
        amount: amount ?? this.amount,
        perUnit: perUnit ?? this.perUnit,
      );
  DirectCostRow copyWithCompanion(FormulaDirectCostsCompanion data) {
    return DirectCostRow(
      id: data.id.present ? data.id.value : this.id,
      formulaId: data.formulaId.present ? data.formulaId.value : this.formulaId,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      name: data.name.present ? data.name.value : this.name,
      amount: data.amount.present ? data.amount.value : this.amount,
      perUnit: data.perUnit.present ? data.perUnit.value : this.perUnit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DirectCostRow(')
          ..write('id: $id, ')
          ..write('formulaId: $formulaId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('perUnit: $perUnit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, formulaId, sortOrder, name, amount, perUnit);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DirectCostRow &&
          other.id == this.id &&
          other.formulaId == this.formulaId &&
          other.sortOrder == this.sortOrder &&
          other.name == this.name &&
          other.amount == this.amount &&
          other.perUnit == this.perUnit);
}

class FormulaDirectCostsCompanion extends UpdateCompanion<DirectCostRow> {
  final Value<int> id;
  final Value<int> formulaId;
  final Value<int> sortOrder;
  final Value<String> name;
  final Value<Rational> amount;
  final Value<bool> perUnit;
  const FormulaDirectCostsCompanion({
    this.id = const Value.absent(),
    this.formulaId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.name = const Value.absent(),
    this.amount = const Value.absent(),
    this.perUnit = const Value.absent(),
  });
  FormulaDirectCostsCompanion.insert({
    this.id = const Value.absent(),
    required int formulaId,
    required int sortOrder,
    required String name,
    required Rational amount,
    this.perUnit = const Value.absent(),
  }) : formulaId = Value(formulaId),
       sortOrder = Value(sortOrder),
       name = Value(name),
       amount = Value(amount);
  static Insertable<DirectCostRow> custom({
    Expression<int>? id,
    Expression<int>? formulaId,
    Expression<int>? sortOrder,
    Expression<String>? name,
    Expression<String>? amount,
    Expression<bool>? perUnit,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (formulaId != null) 'formula_id': formulaId,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (name != null) 'name': name,
      if (amount != null) 'amount': amount,
      if (perUnit != null) 'per_unit': perUnit,
    });
  }

  FormulaDirectCostsCompanion copyWith({
    Value<int>? id,
    Value<int>? formulaId,
    Value<int>? sortOrder,
    Value<String>? name,
    Value<Rational>? amount,
    Value<bool>? perUnit,
  }) {
    return FormulaDirectCostsCompanion(
      id: id ?? this.id,
      formulaId: formulaId ?? this.formulaId,
      sortOrder: sortOrder ?? this.sortOrder,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      perUnit: perUnit ?? this.perUnit,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (formulaId.present) {
      map['formula_id'] = Variable<int>(formulaId.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>($FormulaDirectCostsTable.$converteramount.toSql(amount.value));
    }
    if (perUnit.present) {
      map['per_unit'] = Variable<bool>(perUnit.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FormulaDirectCostsCompanion(')
          ..write('id: $id, ')
          ..write('formulaId: $formulaId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('name: $name, ')
          ..write('amount: $amount, ')
          ..write('perUnit: $perUnit')
          ..write(')'))
        .toString();
  }
}

class $PurchaseBillsTable extends PurchaseBills with TableInfo<$PurchaseBillsTable, PurchaseBillRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PurchaseBillsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _supplierIdMeta = const VerificationMeta('supplierId');
  @override
  late final GeneratedColumn<int> supplierId = GeneratedColumn<int>(
    'supplier_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES suppliers (id)'),
  );
  static const VerificationMeta _billNoMeta = const VerificationMeta('billNo');
  @override
  late final GeneratedColumn<String> billNo = GeneratedColumn<String>(
    'bill_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _billDateMeta = const VerificationMeta('billDate');
  @override
  late final GeneratedColumn<DateTime> billDate = GeneratedColumn<DateTime>(
    'bill_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GstScheme, String> gstScheme = GeneratedColumn<String>(
    'gst_scheme',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<GstScheme>($PurchaseBillsTable.$convertergstScheme);
  static const VerificationMeta _interStateMeta = const VerificationMeta('interState');
  @override
  late final GeneratedColumn<bool> interState = GeneratedColumn<bool>(
    'inter_state',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("inter_state" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> billDiscount = GeneratedColumn<String>(
    'bill_discount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0'),
  ).withConverter<Rational>($PurchaseBillsTable.$converterbillDiscount);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> taxable = GeneratedColumn<String>(
    'taxable',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseBillsTable.$convertertaxable);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> gst = GeneratedColumn<String>(
    'gst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseBillsTable.$convertergst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> charges = GeneratedColumn<String>(
    'charges',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseBillsTable.$convertercharges);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> payable = GeneratedColumn<String>(
    'payable',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseBillsTable.$converterpayable);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _reversedMeta = const VerificationMeta('reversed');
  @override
  late final GeneratedColumn<bool> reversed = GeneratedColumn<bool>(
    'reversed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("reversed" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _irnMeta = const VerificationMeta('irn');
  @override
  late final GeneratedColumn<String> irn = GeneratedColumn<String>(
    'irn',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational?, String> eInvoiceTotal = GeneratedColumn<String>(
    'e_invoice_total',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Rational?>($PurchaseBillsTable.$convertereInvoiceTotaln);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    supplierId,
    billNo,
    billDate,
    gstScheme,
    interState,
    billDiscount,
    taxable,
    gst,
    charges,
    payable,
    notes,
    reversed,
    createdAt,
    irn,
    eInvoiceTotal,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'purchase_bills';
  @override
  VerificationContext validateIntegrity(Insertable<PurchaseBillRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('supplier_id')) {
      context.handle(_supplierIdMeta, supplierId.isAcceptableOrUnknown(data['supplier_id']!, _supplierIdMeta));
    }
    if (data.containsKey('bill_no')) {
      context.handle(_billNoMeta, billNo.isAcceptableOrUnknown(data['bill_no']!, _billNoMeta));
    }
    if (data.containsKey('bill_date')) {
      context.handle(_billDateMeta, billDate.isAcceptableOrUnknown(data['bill_date']!, _billDateMeta));
    } else if (isInserting) {
      context.missing(_billDateMeta);
    }
    if (data.containsKey('inter_state')) {
      context.handle(_interStateMeta, interState.isAcceptableOrUnknown(data['inter_state']!, _interStateMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('reversed')) {
      context.handle(_reversedMeta, reversed.isAcceptableOrUnknown(data['reversed']!, _reversedMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('irn')) {
      context.handle(_irnMeta, irn.isAcceptableOrUnknown(data['irn']!, _irnMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PurchaseBillRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PurchaseBillRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      supplierId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}supplier_id']),
      billNo: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}bill_no'])!,
      billDate: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}bill_date'])!,
      gstScheme: $PurchaseBillsTable.$convertergstScheme.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gst_scheme'])!,
      ),
      interState: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}inter_state'])!,
      billDiscount: $PurchaseBillsTable.$converterbillDiscount.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}bill_discount'])!,
      ),
      taxable: $PurchaseBillsTable.$convertertaxable.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}taxable'])!,
      ),
      gst: $PurchaseBillsTable.$convertergst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gst'])!,
      ),
      charges: $PurchaseBillsTable.$convertercharges.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}charges'])!,
      ),
      payable: $PurchaseBillsTable.$converterpayable.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}payable'])!,
      ),
      notes: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      reversed: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}reversed'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      irn: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}irn']),
      eInvoiceTotal: $PurchaseBillsTable.$convertereInvoiceTotaln.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}e_invoice_total']),
      ),
    );
  }

  @override
  $PurchaseBillsTable createAlias(String alias) {
    return $PurchaseBillsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GstScheme, String, String> $convertergstScheme = const EnumNameConverter<GstScheme>(
    GstScheme.values,
  );
  static TypeConverter<Rational, String> $converterbillDiscount = _r;
  static TypeConverter<Rational, String> $convertertaxable = _r;
  static TypeConverter<Rational, String> $convertergst = _r;
  static TypeConverter<Rational, String> $convertercharges = _r;
  static TypeConverter<Rational, String> $converterpayable = _r;
  static TypeConverter<Rational, String> $convertereInvoiceTotal = _r;
  static TypeConverter<Rational?, String?> $convertereInvoiceTotaln = NullAwareTypeConverter.wrap(
    $convertereInvoiceTotal,
  );
}

class PurchaseBillRow extends DataClass implements Insertable<PurchaseBillRow> {
  final int id;
  final int? supplierId;
  final String billNo;
  final DateTime billDate;

  /// Snapshot of the business GST scheme at posting time.
  final GstScheme gstScheme;
  final bool interState;
  final Rational billDiscount;
  final Rational taxable;
  final Rational gst;
  final Rational charges;
  final Rational payable;
  final String notes;
  final bool reversed;
  final DateTime createdAt;

  /// From a scanned e-invoice QR (schema v5).
  final String? irn;
  final Rational? eInvoiceTotal;
  const PurchaseBillRow({
    required this.id,
    this.supplierId,
    required this.billNo,
    required this.billDate,
    required this.gstScheme,
    required this.interState,
    required this.billDiscount,
    required this.taxable,
    required this.gst,
    required this.charges,
    required this.payable,
    required this.notes,
    required this.reversed,
    required this.createdAt,
    this.irn,
    this.eInvoiceTotal,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || supplierId != null) {
      map['supplier_id'] = Variable<int>(supplierId);
    }
    map['bill_no'] = Variable<String>(billNo);
    map['bill_date'] = Variable<DateTime>(billDate);
    {
      map['gst_scheme'] = Variable<String>($PurchaseBillsTable.$convertergstScheme.toSql(gstScheme));
    }
    map['inter_state'] = Variable<bool>(interState);
    {
      map['bill_discount'] = Variable<String>($PurchaseBillsTable.$converterbillDiscount.toSql(billDiscount));
    }
    {
      map['taxable'] = Variable<String>($PurchaseBillsTable.$convertertaxable.toSql(taxable));
    }
    {
      map['gst'] = Variable<String>($PurchaseBillsTable.$convertergst.toSql(gst));
    }
    {
      map['charges'] = Variable<String>($PurchaseBillsTable.$convertercharges.toSql(charges));
    }
    {
      map['payable'] = Variable<String>($PurchaseBillsTable.$converterpayable.toSql(payable));
    }
    map['notes'] = Variable<String>(notes);
    map['reversed'] = Variable<bool>(reversed);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || irn != null) {
      map['irn'] = Variable<String>(irn);
    }
    if (!nullToAbsent || eInvoiceTotal != null) {
      map['e_invoice_total'] = Variable<String>($PurchaseBillsTable.$convertereInvoiceTotaln.toSql(eInvoiceTotal));
    }
    return map;
  }

  PurchaseBillsCompanion toCompanion(bool nullToAbsent) {
    return PurchaseBillsCompanion(
      id: Value(id),
      supplierId: supplierId == null && nullToAbsent ? const Value.absent() : Value(supplierId),
      billNo: Value(billNo),
      billDate: Value(billDate),
      gstScheme: Value(gstScheme),
      interState: Value(interState),
      billDiscount: Value(billDiscount),
      taxable: Value(taxable),
      gst: Value(gst),
      charges: Value(charges),
      payable: Value(payable),
      notes: Value(notes),
      reversed: Value(reversed),
      createdAt: Value(createdAt),
      irn: irn == null && nullToAbsent ? const Value.absent() : Value(irn),
      eInvoiceTotal: eInvoiceTotal == null && nullToAbsent ? const Value.absent() : Value(eInvoiceTotal),
    );
  }

  factory PurchaseBillRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PurchaseBillRow(
      id: serializer.fromJson<int>(json['id']),
      supplierId: serializer.fromJson<int?>(json['supplierId']),
      billNo: serializer.fromJson<String>(json['billNo']),
      billDate: serializer.fromJson<DateTime>(json['billDate']),
      gstScheme: $PurchaseBillsTable.$convertergstScheme.fromJson(serializer.fromJson<String>(json['gstScheme'])),
      interState: serializer.fromJson<bool>(json['interState']),
      billDiscount: serializer.fromJson<Rational>(json['billDiscount']),
      taxable: serializer.fromJson<Rational>(json['taxable']),
      gst: serializer.fromJson<Rational>(json['gst']),
      charges: serializer.fromJson<Rational>(json['charges']),
      payable: serializer.fromJson<Rational>(json['payable']),
      notes: serializer.fromJson<String>(json['notes']),
      reversed: serializer.fromJson<bool>(json['reversed']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      irn: serializer.fromJson<String?>(json['irn']),
      eInvoiceTotal: serializer.fromJson<Rational?>(json['eInvoiceTotal']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'supplierId': serializer.toJson<int?>(supplierId),
      'billNo': serializer.toJson<String>(billNo),
      'billDate': serializer.toJson<DateTime>(billDate),
      'gstScheme': serializer.toJson<String>($PurchaseBillsTable.$convertergstScheme.toJson(gstScheme)),
      'interState': serializer.toJson<bool>(interState),
      'billDiscount': serializer.toJson<Rational>(billDiscount),
      'taxable': serializer.toJson<Rational>(taxable),
      'gst': serializer.toJson<Rational>(gst),
      'charges': serializer.toJson<Rational>(charges),
      'payable': serializer.toJson<Rational>(payable),
      'notes': serializer.toJson<String>(notes),
      'reversed': serializer.toJson<bool>(reversed),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'irn': serializer.toJson<String?>(irn),
      'eInvoiceTotal': serializer.toJson<Rational?>(eInvoiceTotal),
    };
  }

  PurchaseBillRow copyWith({
    int? id,
    Value<int?> supplierId = const Value.absent(),
    String? billNo,
    DateTime? billDate,
    GstScheme? gstScheme,
    bool? interState,
    Rational? billDiscount,
    Rational? taxable,
    Rational? gst,
    Rational? charges,
    Rational? payable,
    String? notes,
    bool? reversed,
    DateTime? createdAt,
    Value<String?> irn = const Value.absent(),
    Value<Rational?> eInvoiceTotal = const Value.absent(),
  }) => PurchaseBillRow(
    id: id ?? this.id,
    supplierId: supplierId.present ? supplierId.value : this.supplierId,
    billNo: billNo ?? this.billNo,
    billDate: billDate ?? this.billDate,
    gstScheme: gstScheme ?? this.gstScheme,
    interState: interState ?? this.interState,
    billDiscount: billDiscount ?? this.billDiscount,
    taxable: taxable ?? this.taxable,
    gst: gst ?? this.gst,
    charges: charges ?? this.charges,
    payable: payable ?? this.payable,
    notes: notes ?? this.notes,
    reversed: reversed ?? this.reversed,
    createdAt: createdAt ?? this.createdAt,
    irn: irn.present ? irn.value : this.irn,
    eInvoiceTotal: eInvoiceTotal.present ? eInvoiceTotal.value : this.eInvoiceTotal,
  );
  PurchaseBillRow copyWithCompanion(PurchaseBillsCompanion data) {
    return PurchaseBillRow(
      id: data.id.present ? data.id.value : this.id,
      supplierId: data.supplierId.present ? data.supplierId.value : this.supplierId,
      billNo: data.billNo.present ? data.billNo.value : this.billNo,
      billDate: data.billDate.present ? data.billDate.value : this.billDate,
      gstScheme: data.gstScheme.present ? data.gstScheme.value : this.gstScheme,
      interState: data.interState.present ? data.interState.value : this.interState,
      billDiscount: data.billDiscount.present ? data.billDiscount.value : this.billDiscount,
      taxable: data.taxable.present ? data.taxable.value : this.taxable,
      gst: data.gst.present ? data.gst.value : this.gst,
      charges: data.charges.present ? data.charges.value : this.charges,
      payable: data.payable.present ? data.payable.value : this.payable,
      notes: data.notes.present ? data.notes.value : this.notes,
      reversed: data.reversed.present ? data.reversed.value : this.reversed,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      irn: data.irn.present ? data.irn.value : this.irn,
      eInvoiceTotal: data.eInvoiceTotal.present ? data.eInvoiceTotal.value : this.eInvoiceTotal,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseBillRow(')
          ..write('id: $id, ')
          ..write('supplierId: $supplierId, ')
          ..write('billNo: $billNo, ')
          ..write('billDate: $billDate, ')
          ..write('gstScheme: $gstScheme, ')
          ..write('interState: $interState, ')
          ..write('billDiscount: $billDiscount, ')
          ..write('taxable: $taxable, ')
          ..write('gst: $gst, ')
          ..write('charges: $charges, ')
          ..write('payable: $payable, ')
          ..write('notes: $notes, ')
          ..write('reversed: $reversed, ')
          ..write('createdAt: $createdAt, ')
          ..write('irn: $irn, ')
          ..write('eInvoiceTotal: $eInvoiceTotal')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    supplierId,
    billNo,
    billDate,
    gstScheme,
    interState,
    billDiscount,
    taxable,
    gst,
    charges,
    payable,
    notes,
    reversed,
    createdAt,
    irn,
    eInvoiceTotal,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PurchaseBillRow &&
          other.id == this.id &&
          other.supplierId == this.supplierId &&
          other.billNo == this.billNo &&
          other.billDate == this.billDate &&
          other.gstScheme == this.gstScheme &&
          other.interState == this.interState &&
          other.billDiscount == this.billDiscount &&
          other.taxable == this.taxable &&
          other.gst == this.gst &&
          other.charges == this.charges &&
          other.payable == this.payable &&
          other.notes == this.notes &&
          other.reversed == this.reversed &&
          other.createdAt == this.createdAt &&
          other.irn == this.irn &&
          other.eInvoiceTotal == this.eInvoiceTotal);
}

class PurchaseBillsCompanion extends UpdateCompanion<PurchaseBillRow> {
  final Value<int> id;
  final Value<int?> supplierId;
  final Value<String> billNo;
  final Value<DateTime> billDate;
  final Value<GstScheme> gstScheme;
  final Value<bool> interState;
  final Value<Rational> billDiscount;
  final Value<Rational> taxable;
  final Value<Rational> gst;
  final Value<Rational> charges;
  final Value<Rational> payable;
  final Value<String> notes;
  final Value<bool> reversed;
  final Value<DateTime> createdAt;
  final Value<String?> irn;
  final Value<Rational?> eInvoiceTotal;
  const PurchaseBillsCompanion({
    this.id = const Value.absent(),
    this.supplierId = const Value.absent(),
    this.billNo = const Value.absent(),
    this.billDate = const Value.absent(),
    this.gstScheme = const Value.absent(),
    this.interState = const Value.absent(),
    this.billDiscount = const Value.absent(),
    this.taxable = const Value.absent(),
    this.gst = const Value.absent(),
    this.charges = const Value.absent(),
    this.payable = const Value.absent(),
    this.notes = const Value.absent(),
    this.reversed = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.irn = const Value.absent(),
    this.eInvoiceTotal = const Value.absent(),
  });
  PurchaseBillsCompanion.insert({
    this.id = const Value.absent(),
    this.supplierId = const Value.absent(),
    this.billNo = const Value.absent(),
    required DateTime billDate,
    required GstScheme gstScheme,
    this.interState = const Value.absent(),
    this.billDiscount = const Value.absent(),
    required Rational taxable,
    required Rational gst,
    required Rational charges,
    required Rational payable,
    this.notes = const Value.absent(),
    this.reversed = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.irn = const Value.absent(),
    this.eInvoiceTotal = const Value.absent(),
  }) : billDate = Value(billDate),
       gstScheme = Value(gstScheme),
       taxable = Value(taxable),
       gst = Value(gst),
       charges = Value(charges),
       payable = Value(payable);
  static Insertable<PurchaseBillRow> custom({
    Expression<int>? id,
    Expression<int>? supplierId,
    Expression<String>? billNo,
    Expression<DateTime>? billDate,
    Expression<String>? gstScheme,
    Expression<bool>? interState,
    Expression<String>? billDiscount,
    Expression<String>? taxable,
    Expression<String>? gst,
    Expression<String>? charges,
    Expression<String>? payable,
    Expression<String>? notes,
    Expression<bool>? reversed,
    Expression<DateTime>? createdAt,
    Expression<String>? irn,
    Expression<String>? eInvoiceTotal,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (supplierId != null) 'supplier_id': supplierId,
      if (billNo != null) 'bill_no': billNo,
      if (billDate != null) 'bill_date': billDate,
      if (gstScheme != null) 'gst_scheme': gstScheme,
      if (interState != null) 'inter_state': interState,
      if (billDiscount != null) 'bill_discount': billDiscount,
      if (taxable != null) 'taxable': taxable,
      if (gst != null) 'gst': gst,
      if (charges != null) 'charges': charges,
      if (payable != null) 'payable': payable,
      if (notes != null) 'notes': notes,
      if (reversed != null) 'reversed': reversed,
      if (createdAt != null) 'created_at': createdAt,
      if (irn != null) 'irn': irn,
      if (eInvoiceTotal != null) 'e_invoice_total': eInvoiceTotal,
    });
  }

  PurchaseBillsCompanion copyWith({
    Value<int>? id,
    Value<int?>? supplierId,
    Value<String>? billNo,
    Value<DateTime>? billDate,
    Value<GstScheme>? gstScheme,
    Value<bool>? interState,
    Value<Rational>? billDiscount,
    Value<Rational>? taxable,
    Value<Rational>? gst,
    Value<Rational>? charges,
    Value<Rational>? payable,
    Value<String>? notes,
    Value<bool>? reversed,
    Value<DateTime>? createdAt,
    Value<String?>? irn,
    Value<Rational?>? eInvoiceTotal,
  }) {
    return PurchaseBillsCompanion(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      billNo: billNo ?? this.billNo,
      billDate: billDate ?? this.billDate,
      gstScheme: gstScheme ?? this.gstScheme,
      interState: interState ?? this.interState,
      billDiscount: billDiscount ?? this.billDiscount,
      taxable: taxable ?? this.taxable,
      gst: gst ?? this.gst,
      charges: charges ?? this.charges,
      payable: payable ?? this.payable,
      notes: notes ?? this.notes,
      reversed: reversed ?? this.reversed,
      createdAt: createdAt ?? this.createdAt,
      irn: irn ?? this.irn,
      eInvoiceTotal: eInvoiceTotal ?? this.eInvoiceTotal,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (supplierId.present) {
      map['supplier_id'] = Variable<int>(supplierId.value);
    }
    if (billNo.present) {
      map['bill_no'] = Variable<String>(billNo.value);
    }
    if (billDate.present) {
      map['bill_date'] = Variable<DateTime>(billDate.value);
    }
    if (gstScheme.present) {
      map['gst_scheme'] = Variable<String>($PurchaseBillsTable.$convertergstScheme.toSql(gstScheme.value));
    }
    if (interState.present) {
      map['inter_state'] = Variable<bool>(interState.value);
    }
    if (billDiscount.present) {
      map['bill_discount'] = Variable<String>($PurchaseBillsTable.$converterbillDiscount.toSql(billDiscount.value));
    }
    if (taxable.present) {
      map['taxable'] = Variable<String>($PurchaseBillsTable.$convertertaxable.toSql(taxable.value));
    }
    if (gst.present) {
      map['gst'] = Variable<String>($PurchaseBillsTable.$convertergst.toSql(gst.value));
    }
    if (charges.present) {
      map['charges'] = Variable<String>($PurchaseBillsTable.$convertercharges.toSql(charges.value));
    }
    if (payable.present) {
      map['payable'] = Variable<String>($PurchaseBillsTable.$converterpayable.toSql(payable.value));
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (reversed.present) {
      map['reversed'] = Variable<bool>(reversed.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (irn.present) {
      map['irn'] = Variable<String>(irn.value);
    }
    if (eInvoiceTotal.present) {
      map['e_invoice_total'] = Variable<String>(
        $PurchaseBillsTable.$convertereInvoiceTotaln.toSql(eInvoiceTotal.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseBillsCompanion(')
          ..write('id: $id, ')
          ..write('supplierId: $supplierId, ')
          ..write('billNo: $billNo, ')
          ..write('billDate: $billDate, ')
          ..write('gstScheme: $gstScheme, ')
          ..write('interState: $interState, ')
          ..write('billDiscount: $billDiscount, ')
          ..write('taxable: $taxable, ')
          ..write('gst: $gst, ')
          ..write('charges: $charges, ')
          ..write('payable: $payable, ')
          ..write('notes: $notes, ')
          ..write('reversed: $reversed, ')
          ..write('createdAt: $createdAt, ')
          ..write('irn: $irn, ')
          ..write('eInvoiceTotal: $eInvoiceTotal')
          ..write(')'))
        .toString();
  }
}

class $PurchaseBillLinesTable extends PurchaseBillLines with TableInfo<$PurchaseBillLinesTable, PurchaseLineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PurchaseBillLinesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<int> billId = GeneratedColumn<int>(
    'bill_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES purchase_bills (id)'),
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES items (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> qty = GeneratedColumn<String>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseBillLinesTable.$converterqty);
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> rate = GeneratedColumn<String>(
    'rate',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseBillLinesTable.$converterrate);
  static const VerificationMeta _rateIncludesTaxMeta = const VerificationMeta('rateIncludesTax');
  @override
  late final GeneratedColumn<bool> rateIncludesTax = GeneratedColumn<bool>(
    'rate_includes_tax',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("rate_includes_tax" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> lineDiscount = GeneratedColumn<String>(
    'line_discount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0'),
  ).withConverter<Rational>($PurchaseBillLinesTable.$converterlineDiscount);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> gstRate = GeneratedColumn<String>(
    'gst_rate',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseBillLinesTable.$convertergstRate);
  static const VerificationMeta _itcEligibleMeta = const VerificationMeta('itcEligible');
  @override
  late final GeneratedColumn<bool> itcEligible = GeneratedColumn<bool>(
    'itc_eligible',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("itc_eligible" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> taxable = GeneratedColumn<String>(
    'taxable',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseBillLinesTable.$convertertaxable);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> gst = GeneratedColumn<String>(
    'gst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseBillLinesTable.$convertergst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> landedValue = GeneratedColumn<String>(
    'landed_value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseBillLinesTable.$converterlandedValue);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> stockQty = GeneratedColumn<String>(
    'stock_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseBillLinesTable.$converterstockQty);
  static const VerificationMeta _lotIdMeta = const VerificationMeta('lotId');
  @override
  late final GeneratedColumn<String> lotId = GeneratedColumn<String>(
    'lot_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    billId,
    itemId,
    qty,
    unit,
    rate,
    rateIncludesTax,
    lineDiscount,
    gstRate,
    itcEligible,
    taxable,
    gst,
    landedValue,
    stockQty,
    lotId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'purchase_bill_lines';
  @override
  VerificationContext validateIntegrity(Insertable<PurchaseLineRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('bill_id')) {
      context.handle(_billIdMeta, billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta));
    } else if (isInserting) {
      context.missing(_billIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(_unitMeta, unit.isAcceptableOrUnknown(data['unit']!, _unitMeta));
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('rate_includes_tax')) {
      context.handle(
        _rateIncludesTaxMeta,
        rateIncludesTax.isAcceptableOrUnknown(data['rate_includes_tax']!, _rateIncludesTaxMeta),
      );
    }
    if (data.containsKey('itc_eligible')) {
      context.handle(_itcEligibleMeta, itcEligible.isAcceptableOrUnknown(data['itc_eligible']!, _itcEligibleMeta));
    }
    if (data.containsKey('lot_id')) {
      context.handle(_lotIdMeta, lotId.isAcceptableOrUnknown(data['lot_id']!, _lotIdMeta));
    } else if (isInserting) {
      context.missing(_lotIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PurchaseLineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PurchaseLineRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      billId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}bill_id'])!,
      itemId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}item_id'])!,
      qty: $PurchaseBillLinesTable.$converterqty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}qty'])!,
      ),
      unit: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}unit'])!,
      rate: $PurchaseBillLinesTable.$converterrate.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}rate'])!,
      ),
      rateIncludesTax: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}rate_includes_tax'],
      )!,
      lineDiscount: $PurchaseBillLinesTable.$converterlineDiscount.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}line_discount'])!,
      ),
      gstRate: $PurchaseBillLinesTable.$convertergstRate.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gst_rate'])!,
      ),
      itcEligible: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}itc_eligible'])!,
      taxable: $PurchaseBillLinesTable.$convertertaxable.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}taxable'])!,
      ),
      gst: $PurchaseBillLinesTable.$convertergst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gst'])!,
      ),
      landedValue: $PurchaseBillLinesTable.$converterlandedValue.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}landed_value'])!,
      ),
      stockQty: $PurchaseBillLinesTable.$converterstockQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}stock_qty'])!,
      ),
      lotId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}lot_id'])!,
    );
  }

  @override
  $PurchaseBillLinesTable createAlias(String alias) {
    return $PurchaseBillLinesTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converterqty = _r;
  static TypeConverter<Rational, String> $converterrate = _r;
  static TypeConverter<Rational, String> $converterlineDiscount = _r;
  static TypeConverter<Rational, String> $convertergstRate = _r;
  static TypeConverter<Rational, String> $convertertaxable = _r;
  static TypeConverter<Rational, String> $convertergst = _r;
  static TypeConverter<Rational, String> $converterlandedValue = _r;
  static TypeConverter<Rational, String> $converterstockQty = _r;
}

class PurchaseLineRow extends DataClass implements Insertable<PurchaseLineRow> {
  final int id;
  final int billId;
  final int itemId;
  final Rational qty;
  final String unit;
  final Rational rate;
  final bool rateIncludesTax;
  final Rational lineDiscount;
  final Rational gstRate;
  final bool itcEligible;
  final Rational taxable;
  final Rational gst;
  final Rational landedValue;
  final Rational stockQty;
  final String lotId;
  const PurchaseLineRow({
    required this.id,
    required this.billId,
    required this.itemId,
    required this.qty,
    required this.unit,
    required this.rate,
    required this.rateIncludesTax,
    required this.lineDiscount,
    required this.gstRate,
    required this.itcEligible,
    required this.taxable,
    required this.gst,
    required this.landedValue,
    required this.stockQty,
    required this.lotId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['bill_id'] = Variable<int>(billId);
    map['item_id'] = Variable<int>(itemId);
    {
      map['qty'] = Variable<String>($PurchaseBillLinesTable.$converterqty.toSql(qty));
    }
    map['unit'] = Variable<String>(unit);
    {
      map['rate'] = Variable<String>($PurchaseBillLinesTable.$converterrate.toSql(rate));
    }
    map['rate_includes_tax'] = Variable<bool>(rateIncludesTax);
    {
      map['line_discount'] = Variable<String>($PurchaseBillLinesTable.$converterlineDiscount.toSql(lineDiscount));
    }
    {
      map['gst_rate'] = Variable<String>($PurchaseBillLinesTable.$convertergstRate.toSql(gstRate));
    }
    map['itc_eligible'] = Variable<bool>(itcEligible);
    {
      map['taxable'] = Variable<String>($PurchaseBillLinesTable.$convertertaxable.toSql(taxable));
    }
    {
      map['gst'] = Variable<String>($PurchaseBillLinesTable.$convertergst.toSql(gst));
    }
    {
      map['landed_value'] = Variable<String>($PurchaseBillLinesTable.$converterlandedValue.toSql(landedValue));
    }
    {
      map['stock_qty'] = Variable<String>($PurchaseBillLinesTable.$converterstockQty.toSql(stockQty));
    }
    map['lot_id'] = Variable<String>(lotId);
    return map;
  }

  PurchaseBillLinesCompanion toCompanion(bool nullToAbsent) {
    return PurchaseBillLinesCompanion(
      id: Value(id),
      billId: Value(billId),
      itemId: Value(itemId),
      qty: Value(qty),
      unit: Value(unit),
      rate: Value(rate),
      rateIncludesTax: Value(rateIncludesTax),
      lineDiscount: Value(lineDiscount),
      gstRate: Value(gstRate),
      itcEligible: Value(itcEligible),
      taxable: Value(taxable),
      gst: Value(gst),
      landedValue: Value(landedValue),
      stockQty: Value(stockQty),
      lotId: Value(lotId),
    );
  }

  factory PurchaseLineRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PurchaseLineRow(
      id: serializer.fromJson<int>(json['id']),
      billId: serializer.fromJson<int>(json['billId']),
      itemId: serializer.fromJson<int>(json['itemId']),
      qty: serializer.fromJson<Rational>(json['qty']),
      unit: serializer.fromJson<String>(json['unit']),
      rate: serializer.fromJson<Rational>(json['rate']),
      rateIncludesTax: serializer.fromJson<bool>(json['rateIncludesTax']),
      lineDiscount: serializer.fromJson<Rational>(json['lineDiscount']),
      gstRate: serializer.fromJson<Rational>(json['gstRate']),
      itcEligible: serializer.fromJson<bool>(json['itcEligible']),
      taxable: serializer.fromJson<Rational>(json['taxable']),
      gst: serializer.fromJson<Rational>(json['gst']),
      landedValue: serializer.fromJson<Rational>(json['landedValue']),
      stockQty: serializer.fromJson<Rational>(json['stockQty']),
      lotId: serializer.fromJson<String>(json['lotId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'billId': serializer.toJson<int>(billId),
      'itemId': serializer.toJson<int>(itemId),
      'qty': serializer.toJson<Rational>(qty),
      'unit': serializer.toJson<String>(unit),
      'rate': serializer.toJson<Rational>(rate),
      'rateIncludesTax': serializer.toJson<bool>(rateIncludesTax),
      'lineDiscount': serializer.toJson<Rational>(lineDiscount),
      'gstRate': serializer.toJson<Rational>(gstRate),
      'itcEligible': serializer.toJson<bool>(itcEligible),
      'taxable': serializer.toJson<Rational>(taxable),
      'gst': serializer.toJson<Rational>(gst),
      'landedValue': serializer.toJson<Rational>(landedValue),
      'stockQty': serializer.toJson<Rational>(stockQty),
      'lotId': serializer.toJson<String>(lotId),
    };
  }

  PurchaseLineRow copyWith({
    int? id,
    int? billId,
    int? itemId,
    Rational? qty,
    String? unit,
    Rational? rate,
    bool? rateIncludesTax,
    Rational? lineDiscount,
    Rational? gstRate,
    bool? itcEligible,
    Rational? taxable,
    Rational? gst,
    Rational? landedValue,
    Rational? stockQty,
    String? lotId,
  }) => PurchaseLineRow(
    id: id ?? this.id,
    billId: billId ?? this.billId,
    itemId: itemId ?? this.itemId,
    qty: qty ?? this.qty,
    unit: unit ?? this.unit,
    rate: rate ?? this.rate,
    rateIncludesTax: rateIncludesTax ?? this.rateIncludesTax,
    lineDiscount: lineDiscount ?? this.lineDiscount,
    gstRate: gstRate ?? this.gstRate,
    itcEligible: itcEligible ?? this.itcEligible,
    taxable: taxable ?? this.taxable,
    gst: gst ?? this.gst,
    landedValue: landedValue ?? this.landedValue,
    stockQty: stockQty ?? this.stockQty,
    lotId: lotId ?? this.lotId,
  );
  PurchaseLineRow copyWithCompanion(PurchaseBillLinesCompanion data) {
    return PurchaseLineRow(
      id: data.id.present ? data.id.value : this.id,
      billId: data.billId.present ? data.billId.value : this.billId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      qty: data.qty.present ? data.qty.value : this.qty,
      unit: data.unit.present ? data.unit.value : this.unit,
      rate: data.rate.present ? data.rate.value : this.rate,
      rateIncludesTax: data.rateIncludesTax.present ? data.rateIncludesTax.value : this.rateIncludesTax,
      lineDiscount: data.lineDiscount.present ? data.lineDiscount.value : this.lineDiscount,
      gstRate: data.gstRate.present ? data.gstRate.value : this.gstRate,
      itcEligible: data.itcEligible.present ? data.itcEligible.value : this.itcEligible,
      taxable: data.taxable.present ? data.taxable.value : this.taxable,
      gst: data.gst.present ? data.gst.value : this.gst,
      landedValue: data.landedValue.present ? data.landedValue.value : this.landedValue,
      stockQty: data.stockQty.present ? data.stockQty.value : this.stockQty,
      lotId: data.lotId.present ? data.lotId.value : this.lotId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseLineRow(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('itemId: $itemId, ')
          ..write('qty: $qty, ')
          ..write('unit: $unit, ')
          ..write('rate: $rate, ')
          ..write('rateIncludesTax: $rateIncludesTax, ')
          ..write('lineDiscount: $lineDiscount, ')
          ..write('gstRate: $gstRate, ')
          ..write('itcEligible: $itcEligible, ')
          ..write('taxable: $taxable, ')
          ..write('gst: $gst, ')
          ..write('landedValue: $landedValue, ')
          ..write('stockQty: $stockQty, ')
          ..write('lotId: $lotId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    billId,
    itemId,
    qty,
    unit,
    rate,
    rateIncludesTax,
    lineDiscount,
    gstRate,
    itcEligible,
    taxable,
    gst,
    landedValue,
    stockQty,
    lotId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PurchaseLineRow &&
          other.id == this.id &&
          other.billId == this.billId &&
          other.itemId == this.itemId &&
          other.qty == this.qty &&
          other.unit == this.unit &&
          other.rate == this.rate &&
          other.rateIncludesTax == this.rateIncludesTax &&
          other.lineDiscount == this.lineDiscount &&
          other.gstRate == this.gstRate &&
          other.itcEligible == this.itcEligible &&
          other.taxable == this.taxable &&
          other.gst == this.gst &&
          other.landedValue == this.landedValue &&
          other.stockQty == this.stockQty &&
          other.lotId == this.lotId);
}

class PurchaseBillLinesCompanion extends UpdateCompanion<PurchaseLineRow> {
  final Value<int> id;
  final Value<int> billId;
  final Value<int> itemId;
  final Value<Rational> qty;
  final Value<String> unit;
  final Value<Rational> rate;
  final Value<bool> rateIncludesTax;
  final Value<Rational> lineDiscount;
  final Value<Rational> gstRate;
  final Value<bool> itcEligible;
  final Value<Rational> taxable;
  final Value<Rational> gst;
  final Value<Rational> landedValue;
  final Value<Rational> stockQty;
  final Value<String> lotId;
  const PurchaseBillLinesCompanion({
    this.id = const Value.absent(),
    this.billId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.qty = const Value.absent(),
    this.unit = const Value.absent(),
    this.rate = const Value.absent(),
    this.rateIncludesTax = const Value.absent(),
    this.lineDiscount = const Value.absent(),
    this.gstRate = const Value.absent(),
    this.itcEligible = const Value.absent(),
    this.taxable = const Value.absent(),
    this.gst = const Value.absent(),
    this.landedValue = const Value.absent(),
    this.stockQty = const Value.absent(),
    this.lotId = const Value.absent(),
  });
  PurchaseBillLinesCompanion.insert({
    this.id = const Value.absent(),
    required int billId,
    required int itemId,
    required Rational qty,
    required String unit,
    required Rational rate,
    this.rateIncludesTax = const Value.absent(),
    this.lineDiscount = const Value.absent(),
    required Rational gstRate,
    this.itcEligible = const Value.absent(),
    required Rational taxable,
    required Rational gst,
    required Rational landedValue,
    required Rational stockQty,
    required String lotId,
  }) : billId = Value(billId),
       itemId = Value(itemId),
       qty = Value(qty),
       unit = Value(unit),
       rate = Value(rate),
       gstRate = Value(gstRate),
       taxable = Value(taxable),
       gst = Value(gst),
       landedValue = Value(landedValue),
       stockQty = Value(stockQty),
       lotId = Value(lotId);
  static Insertable<PurchaseLineRow> custom({
    Expression<int>? id,
    Expression<int>? billId,
    Expression<int>? itemId,
    Expression<String>? qty,
    Expression<String>? unit,
    Expression<String>? rate,
    Expression<bool>? rateIncludesTax,
    Expression<String>? lineDiscount,
    Expression<String>? gstRate,
    Expression<bool>? itcEligible,
    Expression<String>? taxable,
    Expression<String>? gst,
    Expression<String>? landedValue,
    Expression<String>? stockQty,
    Expression<String>? lotId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (billId != null) 'bill_id': billId,
      if (itemId != null) 'item_id': itemId,
      if (qty != null) 'qty': qty,
      if (unit != null) 'unit': unit,
      if (rate != null) 'rate': rate,
      if (rateIncludesTax != null) 'rate_includes_tax': rateIncludesTax,
      if (lineDiscount != null) 'line_discount': lineDiscount,
      if (gstRate != null) 'gst_rate': gstRate,
      if (itcEligible != null) 'itc_eligible': itcEligible,
      if (taxable != null) 'taxable': taxable,
      if (gst != null) 'gst': gst,
      if (landedValue != null) 'landed_value': landedValue,
      if (stockQty != null) 'stock_qty': stockQty,
      if (lotId != null) 'lot_id': lotId,
    });
  }

  PurchaseBillLinesCompanion copyWith({
    Value<int>? id,
    Value<int>? billId,
    Value<int>? itemId,
    Value<Rational>? qty,
    Value<String>? unit,
    Value<Rational>? rate,
    Value<bool>? rateIncludesTax,
    Value<Rational>? lineDiscount,
    Value<Rational>? gstRate,
    Value<bool>? itcEligible,
    Value<Rational>? taxable,
    Value<Rational>? gst,
    Value<Rational>? landedValue,
    Value<Rational>? stockQty,
    Value<String>? lotId,
  }) {
    return PurchaseBillLinesCompanion(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      itemId: itemId ?? this.itemId,
      qty: qty ?? this.qty,
      unit: unit ?? this.unit,
      rate: rate ?? this.rate,
      rateIncludesTax: rateIncludesTax ?? this.rateIncludesTax,
      lineDiscount: lineDiscount ?? this.lineDiscount,
      gstRate: gstRate ?? this.gstRate,
      itcEligible: itcEligible ?? this.itcEligible,
      taxable: taxable ?? this.taxable,
      gst: gst ?? this.gst,
      landedValue: landedValue ?? this.landedValue,
      stockQty: stockQty ?? this.stockQty,
      lotId: lotId ?? this.lotId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (billId.present) {
      map['bill_id'] = Variable<int>(billId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (qty.present) {
      map['qty'] = Variable<String>($PurchaseBillLinesTable.$converterqty.toSql(qty.value));
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (rate.present) {
      map['rate'] = Variable<String>($PurchaseBillLinesTable.$converterrate.toSql(rate.value));
    }
    if (rateIncludesTax.present) {
      map['rate_includes_tax'] = Variable<bool>(rateIncludesTax.value);
    }
    if (lineDiscount.present) {
      map['line_discount'] = Variable<String>($PurchaseBillLinesTable.$converterlineDiscount.toSql(lineDiscount.value));
    }
    if (gstRate.present) {
      map['gst_rate'] = Variable<String>($PurchaseBillLinesTable.$convertergstRate.toSql(gstRate.value));
    }
    if (itcEligible.present) {
      map['itc_eligible'] = Variable<bool>(itcEligible.value);
    }
    if (taxable.present) {
      map['taxable'] = Variable<String>($PurchaseBillLinesTable.$convertertaxable.toSql(taxable.value));
    }
    if (gst.present) {
      map['gst'] = Variable<String>($PurchaseBillLinesTable.$convertergst.toSql(gst.value));
    }
    if (landedValue.present) {
      map['landed_value'] = Variable<String>($PurchaseBillLinesTable.$converterlandedValue.toSql(landedValue.value));
    }
    if (stockQty.present) {
      map['stock_qty'] = Variable<String>($PurchaseBillLinesTable.$converterstockQty.toSql(stockQty.value));
    }
    if (lotId.present) {
      map['lot_id'] = Variable<String>(lotId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseBillLinesCompanion(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('itemId: $itemId, ')
          ..write('qty: $qty, ')
          ..write('unit: $unit, ')
          ..write('rate: $rate, ')
          ..write('rateIncludesTax: $rateIncludesTax, ')
          ..write('lineDiscount: $lineDiscount, ')
          ..write('gstRate: $gstRate, ')
          ..write('itcEligible: $itcEligible, ')
          ..write('taxable: $taxable, ')
          ..write('gst: $gst, ')
          ..write('landedValue: $landedValue, ')
          ..write('stockQty: $stockQty, ')
          ..write('lotId: $lotId')
          ..write(')'))
        .toString();
  }
}

class $PurchaseChargesTable extends PurchaseCharges with TableInfo<$PurchaseChargesTable, PurchaseChargeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PurchaseChargesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<int> billId = GeneratedColumn<int>(
    'bill_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES purchase_bills (id)'),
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
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> amount = GeneratedColumn<String>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PurchaseChargesTable.$converteramount);
  @override
  List<GeneratedColumn> get $columns => [id, billId, name, amount];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'purchase_charges';
  @override
  VerificationContext validateIntegrity(Insertable<PurchaseChargeRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('bill_id')) {
      context.handle(_billIdMeta, billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta));
    } else if (isInserting) {
      context.missing(_billIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PurchaseChargeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PurchaseChargeRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      billId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}bill_id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      amount: $PurchaseChargesTable.$converteramount.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}amount'])!,
      ),
    );
  }

  @override
  $PurchaseChargesTable createAlias(String alias) {
    return $PurchaseChargesTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converteramount = _r;
}

class PurchaseChargeRow extends DataClass implements Insertable<PurchaseChargeRow> {
  final int id;
  final int billId;
  final String name;
  final Rational amount;
  const PurchaseChargeRow({required this.id, required this.billId, required this.name, required this.amount});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['bill_id'] = Variable<int>(billId);
    map['name'] = Variable<String>(name);
    {
      map['amount'] = Variable<String>($PurchaseChargesTable.$converteramount.toSql(amount));
    }
    return map;
  }

  PurchaseChargesCompanion toCompanion(bool nullToAbsent) {
    return PurchaseChargesCompanion(id: Value(id), billId: Value(billId), name: Value(name), amount: Value(amount));
  }

  factory PurchaseChargeRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PurchaseChargeRow(
      id: serializer.fromJson<int>(json['id']),
      billId: serializer.fromJson<int>(json['billId']),
      name: serializer.fromJson<String>(json['name']),
      amount: serializer.fromJson<Rational>(json['amount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'billId': serializer.toJson<int>(billId),
      'name': serializer.toJson<String>(name),
      'amount': serializer.toJson<Rational>(amount),
    };
  }

  PurchaseChargeRow copyWith({int? id, int? billId, String? name, Rational? amount}) => PurchaseChargeRow(
    id: id ?? this.id,
    billId: billId ?? this.billId,
    name: name ?? this.name,
    amount: amount ?? this.amount,
  );
  PurchaseChargeRow copyWithCompanion(PurchaseChargesCompanion data) {
    return PurchaseChargeRow(
      id: data.id.present ? data.id.value : this.id,
      billId: data.billId.present ? data.billId.value : this.billId,
      name: data.name.present ? data.name.value : this.name,
      amount: data.amount.present ? data.amount.value : this.amount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseChargeRow(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('name: $name, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, billId, name, amount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PurchaseChargeRow &&
          other.id == this.id &&
          other.billId == this.billId &&
          other.name == this.name &&
          other.amount == this.amount);
}

class PurchaseChargesCompanion extends UpdateCompanion<PurchaseChargeRow> {
  final Value<int> id;
  final Value<int> billId;
  final Value<String> name;
  final Value<Rational> amount;
  const PurchaseChargesCompanion({
    this.id = const Value.absent(),
    this.billId = const Value.absent(),
    this.name = const Value.absent(),
    this.amount = const Value.absent(),
  });
  PurchaseChargesCompanion.insert({
    this.id = const Value.absent(),
    required int billId,
    required String name,
    required Rational amount,
  }) : billId = Value(billId),
       name = Value(name),
       amount = Value(amount);
  static Insertable<PurchaseChargeRow> custom({
    Expression<int>? id,
    Expression<int>? billId,
    Expression<String>? name,
    Expression<String>? amount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (billId != null) 'bill_id': billId,
      if (name != null) 'name': name,
      if (amount != null) 'amount': amount,
    });
  }

  PurchaseChargesCompanion copyWith({
    Value<int>? id,
    Value<int>? billId,
    Value<String>? name,
    Value<Rational>? amount,
  }) {
    return PurchaseChargesCompanion(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      name: name ?? this.name,
      amount: amount ?? this.amount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (billId.present) {
      map['bill_id'] = Variable<int>(billId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>($PurchaseChargesTable.$converteramount.toSql(amount.value));
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseChargesCompanion(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('name: $name, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }
}

class $LotsTable extends Lots with TableInfo<$LotsTable, LotRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES items (id)'),
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta('receivedAt');
  @override
  late final GeneratedColumn<DateTime> receivedAt = GeneratedColumn<DateTime>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiryMeta = const VerificationMeta('expiry');
  @override
  late final GeneratedColumn<DateTime> expiry = GeneratedColumn<DateTime>(
    'expiry',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _batchNoMeta = const VerificationMeta('batchNo');
  @override
  late final GeneratedColumn<String> batchNo = GeneratedColumn<String>(
    'batch_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _mfgDateMeta = const VerificationMeta('mfgDate');
  @override
  late final GeneratedColumn<DateTime> mfgDate = GeneratedColumn<DateTime>(
    'mfg_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, itemId, receivedAt, expiry, batchNo, mfgDate];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lots';
  @override
  VerificationContext validateIntegrity(Insertable<LotRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('received_at')) {
      context.handle(_receivedAtMeta, receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta));
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('expiry')) {
      context.handle(_expiryMeta, expiry.isAcceptableOrUnknown(data['expiry']!, _expiryMeta));
    }
    if (data.containsKey('batch_no')) {
      context.handle(_batchNoMeta, batchNo.isAcceptableOrUnknown(data['batch_no']!, _batchNoMeta));
    }
    if (data.containsKey('mfg_date')) {
      context.handle(_mfgDateMeta, mfgDate.isAcceptableOrUnknown(data['mfg_date']!, _mfgDateMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LotRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LotRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      itemId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}item_id'])!,
      receivedAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}received_at'])!,
      expiry: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}expiry']),
      batchNo: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}batch_no'])!,
      mfgDate: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}mfg_date']),
    );
  }

  @override
  $LotsTable createAlias(String alias) {
    return $LotsTable(attachedDatabase, alias);
  }
}

class LotRow extends DataClass implements Insertable<LotRow> {
  final String id;
  final int itemId;
  final DateTime receivedAt;
  final DateTime? expiry;
  final String batchNo;
  final DateTime? mfgDate;
  const LotRow({
    required this.id,
    required this.itemId,
    required this.receivedAt,
    this.expiry,
    required this.batchNo,
    this.mfgDate,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['item_id'] = Variable<int>(itemId);
    map['received_at'] = Variable<DateTime>(receivedAt);
    if (!nullToAbsent || expiry != null) {
      map['expiry'] = Variable<DateTime>(expiry);
    }
    map['batch_no'] = Variable<String>(batchNo);
    if (!nullToAbsent || mfgDate != null) {
      map['mfg_date'] = Variable<DateTime>(mfgDate);
    }
    return map;
  }

  LotsCompanion toCompanion(bool nullToAbsent) {
    return LotsCompanion(
      id: Value(id),
      itemId: Value(itemId),
      receivedAt: Value(receivedAt),
      expiry: expiry == null && nullToAbsent ? const Value.absent() : Value(expiry),
      batchNo: Value(batchNo),
      mfgDate: mfgDate == null && nullToAbsent ? const Value.absent() : Value(mfgDate),
    );
  }

  factory LotRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LotRow(
      id: serializer.fromJson<String>(json['id']),
      itemId: serializer.fromJson<int>(json['itemId']),
      receivedAt: serializer.fromJson<DateTime>(json['receivedAt']),
      expiry: serializer.fromJson<DateTime?>(json['expiry']),
      batchNo: serializer.fromJson<String>(json['batchNo']),
      mfgDate: serializer.fromJson<DateTime?>(json['mfgDate']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'itemId': serializer.toJson<int>(itemId),
      'receivedAt': serializer.toJson<DateTime>(receivedAt),
      'expiry': serializer.toJson<DateTime?>(expiry),
      'batchNo': serializer.toJson<String>(batchNo),
      'mfgDate': serializer.toJson<DateTime?>(mfgDate),
    };
  }

  LotRow copyWith({
    String? id,
    int? itemId,
    DateTime? receivedAt,
    Value<DateTime?> expiry = const Value.absent(),
    String? batchNo,
    Value<DateTime?> mfgDate = const Value.absent(),
  }) => LotRow(
    id: id ?? this.id,
    itemId: itemId ?? this.itemId,
    receivedAt: receivedAt ?? this.receivedAt,
    expiry: expiry.present ? expiry.value : this.expiry,
    batchNo: batchNo ?? this.batchNo,
    mfgDate: mfgDate.present ? mfgDate.value : this.mfgDate,
  );
  LotRow copyWithCompanion(LotsCompanion data) {
    return LotRow(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      receivedAt: data.receivedAt.present ? data.receivedAt.value : this.receivedAt,
      expiry: data.expiry.present ? data.expiry.value : this.expiry,
      batchNo: data.batchNo.present ? data.batchNo.value : this.batchNo,
      mfgDate: data.mfgDate.present ? data.mfgDate.value : this.mfgDate,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LotRow(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('expiry: $expiry, ')
          ..write('batchNo: $batchNo, ')
          ..write('mfgDate: $mfgDate')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, itemId, receivedAt, expiry, batchNo, mfgDate);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LotRow &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.receivedAt == this.receivedAt &&
          other.expiry == this.expiry &&
          other.batchNo == this.batchNo &&
          other.mfgDate == this.mfgDate);
}

class LotsCompanion extends UpdateCompanion<LotRow> {
  final Value<String> id;
  final Value<int> itemId;
  final Value<DateTime> receivedAt;
  final Value<DateTime?> expiry;
  final Value<String> batchNo;
  final Value<DateTime?> mfgDate;
  final Value<int> rowid;
  const LotsCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.expiry = const Value.absent(),
    this.batchNo = const Value.absent(),
    this.mfgDate = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LotsCompanion.insert({
    required String id,
    required int itemId,
    required DateTime receivedAt,
    this.expiry = const Value.absent(),
    this.batchNo = const Value.absent(),
    this.mfgDate = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       itemId = Value(itemId),
       receivedAt = Value(receivedAt);
  static Insertable<LotRow> custom({
    Expression<String>? id,
    Expression<int>? itemId,
    Expression<DateTime>? receivedAt,
    Expression<DateTime>? expiry,
    Expression<String>? batchNo,
    Expression<DateTime>? mfgDate,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (receivedAt != null) 'received_at': receivedAt,
      if (expiry != null) 'expiry': expiry,
      if (batchNo != null) 'batch_no': batchNo,
      if (mfgDate != null) 'mfg_date': mfgDate,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LotsCompanion copyWith({
    Value<String>? id,
    Value<int>? itemId,
    Value<DateTime>? receivedAt,
    Value<DateTime?>? expiry,
    Value<String>? batchNo,
    Value<DateTime?>? mfgDate,
    Value<int>? rowid,
  }) {
    return LotsCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      receivedAt: receivedAt ?? this.receivedAt,
      expiry: expiry ?? this.expiry,
      batchNo: batchNo ?? this.batchNo,
      mfgDate: mfgDate ?? this.mfgDate,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<DateTime>(receivedAt.value);
    }
    if (expiry.present) {
      map['expiry'] = Variable<DateTime>(expiry.value);
    }
    if (batchNo.present) {
      map['batch_no'] = Variable<String>(batchNo.value);
    }
    if (mfgDate.present) {
      map['mfg_date'] = Variable<DateTime>(mfgDate.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LotsCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('expiry: $expiry, ')
          ..write('batchNo: $batchNo, ')
          ..write('mfgDate: $mfgDate, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StockMovementsTable extends StockMovements with TableInfo<$StockMovementsTable, MovementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockMovementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES items (id)'),
  );
  static const VerificationMeta _lotIdMeta = const VerificationMeta('lotId');
  @override
  late final GeneratedColumn<String> lotId = GeneratedColumn<String>(
    'lot_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<MovementType, String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<MovementType>($StockMovementsTable.$convertertype);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> qty = GeneratedColumn<String>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($StockMovementsTable.$converterqty);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($StockMovementsTable.$convertervalue);
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _refMeta = const VerificationMeta('ref');
  @override
  late final GeneratedColumn<String> ref = GeneratedColumn<String>(
    'ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _estimatedMeta = const VerificationMeta('estimated');
  @override
  late final GeneratedColumn<bool> estimated = GeneratedColumn<bool>(
    'estimated',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("estimated" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _reversesMeta = const VerificationMeta('reverses');
  @override
  late final GeneratedColumn<int> reverses = GeneratedColumn<int>(
    'reverses',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, itemId, lotId, type, qty, value, at, ref, note, estimated, reverses];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_movements';
  @override
  VerificationContext validateIntegrity(Insertable<MovementRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('lot_id')) {
      context.handle(_lotIdMeta, lotId.isAcceptableOrUnknown(data['lot_id']!, _lotIdMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('ref')) {
      context.handle(_refMeta, ref.isAcceptableOrUnknown(data['ref']!, _refMeta));
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('estimated')) {
      context.handle(_estimatedMeta, estimated.isAcceptableOrUnknown(data['estimated']!, _estimatedMeta));
    }
    if (data.containsKey('reverses')) {
      context.handle(_reversesMeta, reverses.isAcceptableOrUnknown(data['reverses']!, _reversesMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MovementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MovementRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      itemId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}item_id'])!,
      lotId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}lot_id']),
      type: $StockMovementsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      ),
      qty: $StockMovementsTable.$converterqty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}qty'])!,
      ),
      value: $StockMovementsTable.$convertervalue.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}value'])!,
      ),
      at: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}at'])!,
      ref: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}ref']),
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note'])!,
      estimated: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}estimated'])!,
      reverses: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}reverses']),
    );
  }

  @override
  $StockMovementsTable createAlias(String alias) {
    return $StockMovementsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MovementType, String, String> $convertertype = const EnumNameConverter<MovementType>(
    MovementType.values,
  );
  static TypeConverter<Rational, String> $converterqty = _r;
  static TypeConverter<Rational, String> $convertervalue = _r;
}

class MovementRow extends DataClass implements Insertable<MovementRow> {
  /// Equals the engine sequence number (assigned by the engine, not SQLite).
  final int id;
  final int itemId;
  final String? lotId;
  final MovementType type;
  final Rational qty;
  final Rational value;
  final DateTime at;
  final String? ref;
  final String note;
  final bool estimated;
  final int? reverses;
  const MovementRow({
    required this.id,
    required this.itemId,
    this.lotId,
    required this.type,
    required this.qty,
    required this.value,
    required this.at,
    this.ref,
    required this.note,
    required this.estimated,
    this.reverses,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['item_id'] = Variable<int>(itemId);
    if (!nullToAbsent || lotId != null) {
      map['lot_id'] = Variable<String>(lotId);
    }
    {
      map['type'] = Variable<String>($StockMovementsTable.$convertertype.toSql(type));
    }
    {
      map['qty'] = Variable<String>($StockMovementsTable.$converterqty.toSql(qty));
    }
    {
      map['value'] = Variable<String>($StockMovementsTable.$convertervalue.toSql(value));
    }
    map['at'] = Variable<DateTime>(at);
    if (!nullToAbsent || ref != null) {
      map['ref'] = Variable<String>(ref);
    }
    map['note'] = Variable<String>(note);
    map['estimated'] = Variable<bool>(estimated);
    if (!nullToAbsent || reverses != null) {
      map['reverses'] = Variable<int>(reverses);
    }
    return map;
  }

  StockMovementsCompanion toCompanion(bool nullToAbsent) {
    return StockMovementsCompanion(
      id: Value(id),
      itemId: Value(itemId),
      lotId: lotId == null && nullToAbsent ? const Value.absent() : Value(lotId),
      type: Value(type),
      qty: Value(qty),
      value: Value(value),
      at: Value(at),
      ref: ref == null && nullToAbsent ? const Value.absent() : Value(ref),
      note: Value(note),
      estimated: Value(estimated),
      reverses: reverses == null && nullToAbsent ? const Value.absent() : Value(reverses),
    );
  }

  factory MovementRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MovementRow(
      id: serializer.fromJson<int>(json['id']),
      itemId: serializer.fromJson<int>(json['itemId']),
      lotId: serializer.fromJson<String?>(json['lotId']),
      type: $StockMovementsTable.$convertertype.fromJson(serializer.fromJson<String>(json['type'])),
      qty: serializer.fromJson<Rational>(json['qty']),
      value: serializer.fromJson<Rational>(json['value']),
      at: serializer.fromJson<DateTime>(json['at']),
      ref: serializer.fromJson<String?>(json['ref']),
      note: serializer.fromJson<String>(json['note']),
      estimated: serializer.fromJson<bool>(json['estimated']),
      reverses: serializer.fromJson<int?>(json['reverses']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'itemId': serializer.toJson<int>(itemId),
      'lotId': serializer.toJson<String?>(lotId),
      'type': serializer.toJson<String>($StockMovementsTable.$convertertype.toJson(type)),
      'qty': serializer.toJson<Rational>(qty),
      'value': serializer.toJson<Rational>(value),
      'at': serializer.toJson<DateTime>(at),
      'ref': serializer.toJson<String?>(ref),
      'note': serializer.toJson<String>(note),
      'estimated': serializer.toJson<bool>(estimated),
      'reverses': serializer.toJson<int?>(reverses),
    };
  }

  MovementRow copyWith({
    int? id,
    int? itemId,
    Value<String?> lotId = const Value.absent(),
    MovementType? type,
    Rational? qty,
    Rational? value,
    DateTime? at,
    Value<String?> ref = const Value.absent(),
    String? note,
    bool? estimated,
    Value<int?> reverses = const Value.absent(),
  }) => MovementRow(
    id: id ?? this.id,
    itemId: itemId ?? this.itemId,
    lotId: lotId.present ? lotId.value : this.lotId,
    type: type ?? this.type,
    qty: qty ?? this.qty,
    value: value ?? this.value,
    at: at ?? this.at,
    ref: ref.present ? ref.value : this.ref,
    note: note ?? this.note,
    estimated: estimated ?? this.estimated,
    reverses: reverses.present ? reverses.value : this.reverses,
  );
  MovementRow copyWithCompanion(StockMovementsCompanion data) {
    return MovementRow(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      lotId: data.lotId.present ? data.lotId.value : this.lotId,
      type: data.type.present ? data.type.value : this.type,
      qty: data.qty.present ? data.qty.value : this.qty,
      value: data.value.present ? data.value.value : this.value,
      at: data.at.present ? data.at.value : this.at,
      ref: data.ref.present ? data.ref.value : this.ref,
      note: data.note.present ? data.note.value : this.note,
      estimated: data.estimated.present ? data.estimated.value : this.estimated,
      reverses: data.reverses.present ? data.reverses.value : this.reverses,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MovementRow(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('lotId: $lotId, ')
          ..write('type: $type, ')
          ..write('qty: $qty, ')
          ..write('value: $value, ')
          ..write('at: $at, ')
          ..write('ref: $ref, ')
          ..write('note: $note, ')
          ..write('estimated: $estimated, ')
          ..write('reverses: $reverses')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, itemId, lotId, type, qty, value, at, ref, note, estimated, reverses);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MovementRow &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.lotId == this.lotId &&
          other.type == this.type &&
          other.qty == this.qty &&
          other.value == this.value &&
          other.at == this.at &&
          other.ref == this.ref &&
          other.note == this.note &&
          other.estimated == this.estimated &&
          other.reverses == this.reverses);
}

class StockMovementsCompanion extends UpdateCompanion<MovementRow> {
  final Value<int> id;
  final Value<int> itemId;
  final Value<String?> lotId;
  final Value<MovementType> type;
  final Value<Rational> qty;
  final Value<Rational> value;
  final Value<DateTime> at;
  final Value<String?> ref;
  final Value<String> note;
  final Value<bool> estimated;
  final Value<int?> reverses;
  const StockMovementsCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.lotId = const Value.absent(),
    this.type = const Value.absent(),
    this.qty = const Value.absent(),
    this.value = const Value.absent(),
    this.at = const Value.absent(),
    this.ref = const Value.absent(),
    this.note = const Value.absent(),
    this.estimated = const Value.absent(),
    this.reverses = const Value.absent(),
  });
  StockMovementsCompanion.insert({
    this.id = const Value.absent(),
    required int itemId,
    this.lotId = const Value.absent(),
    required MovementType type,
    required Rational qty,
    required Rational value,
    required DateTime at,
    this.ref = const Value.absent(),
    this.note = const Value.absent(),
    this.estimated = const Value.absent(),
    this.reverses = const Value.absent(),
  }) : itemId = Value(itemId),
       type = Value(type),
       qty = Value(qty),
       value = Value(value),
       at = Value(at);
  static Insertable<MovementRow> custom({
    Expression<int>? id,
    Expression<int>? itemId,
    Expression<String>? lotId,
    Expression<String>? type,
    Expression<String>? qty,
    Expression<String>? value,
    Expression<DateTime>? at,
    Expression<String>? ref,
    Expression<String>? note,
    Expression<bool>? estimated,
    Expression<int>? reverses,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (lotId != null) 'lot_id': lotId,
      if (type != null) 'type': type,
      if (qty != null) 'qty': qty,
      if (value != null) 'value': value,
      if (at != null) 'at': at,
      if (ref != null) 'ref': ref,
      if (note != null) 'note': note,
      if (estimated != null) 'estimated': estimated,
      if (reverses != null) 'reverses': reverses,
    });
  }

  StockMovementsCompanion copyWith({
    Value<int>? id,
    Value<int>? itemId,
    Value<String?>? lotId,
    Value<MovementType>? type,
    Value<Rational>? qty,
    Value<Rational>? value,
    Value<DateTime>? at,
    Value<String?>? ref,
    Value<String>? note,
    Value<bool>? estimated,
    Value<int?>? reverses,
  }) {
    return StockMovementsCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      lotId: lotId ?? this.lotId,
      type: type ?? this.type,
      qty: qty ?? this.qty,
      value: value ?? this.value,
      at: at ?? this.at,
      ref: ref ?? this.ref,
      note: note ?? this.note,
      estimated: estimated ?? this.estimated,
      reverses: reverses ?? this.reverses,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (lotId.present) {
      map['lot_id'] = Variable<String>(lotId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>($StockMovementsTable.$convertertype.toSql(type.value));
    }
    if (qty.present) {
      map['qty'] = Variable<String>($StockMovementsTable.$converterqty.toSql(qty.value));
    }
    if (value.present) {
      map['value'] = Variable<String>($StockMovementsTable.$convertervalue.toSql(value.value));
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (ref.present) {
      map['ref'] = Variable<String>(ref.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (estimated.present) {
      map['estimated'] = Variable<bool>(estimated.value);
    }
    if (reverses.present) {
      map['reverses'] = Variable<int>(reverses.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockMovementsCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('lotId: $lotId, ')
          ..write('type: $type, ')
          ..write('qty: $qty, ')
          ..write('value: $value, ')
          ..write('at: $at, ')
          ..write('ref: $ref, ')
          ..write('note: $note, ')
          ..write('estimated: $estimated, ')
          ..write('reverses: $reverses')
          ..write(')'))
        .toString();
  }
}

class $ProductionRunsTable extends ProductionRuns with TableInfo<$ProductionRunsTable, RunRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductionRunsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _formulaIdMeta = const VerificationMeta('formulaId');
  @override
  late final GeneratedColumn<int> formulaId = GeneratedColumn<int>(
    'formula_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _outputItemIdMeta = const VerificationMeta('outputItemId');
  @override
  late final GeneratedColumn<int> outputItemId = GeneratedColumn<int>(
    'output_item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES items (id)'),
  );
  static const VerificationMeta _runDateMeta = const VerificationMeta('runDate');
  @override
  late final GeneratedColumn<DateTime> runDate = GeneratedColumn<DateTime>(
    'run_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> batches = GeneratedColumn<String>(
    'batches',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunsTable.$converterbatches);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> outputQty = GeneratedColumn<String>(
    'output_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunsTable.$converteroutputQty);
  static const VerificationMeta _outputUnitMeta = const VerificationMeta('outputUnit');
  @override
  late final GeneratedColumn<String> outputUnit = GeneratedColumn<String>(
    'output_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> outputStockQty = GeneratedColumn<String>(
    'output_stock_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunsTable.$converteroutputStockQty);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> plannedStockQty = GeneratedColumn<String>(
    'planned_stock_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunsTable.$converterplannedStockQty);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> materialCost = GeneratedColumn<String>(
    'material_cost',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunsTable.$convertermaterialCost);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> directCost = GeneratedColumn<String>(
    'direct_cost',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunsTable.$converterdirectCost);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> totalCost = GeneratedColumn<String>(
    'total_cost',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunsTable.$convertertotalCost);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> standardUnitCost = GeneratedColumn<String>(
    'standard_unit_cost',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunsTable.$converterstandardUnitCost);
  static const VerificationMeta _lotIdMeta = const VerificationMeta('lotId');
  @override
  late final GeneratedColumn<String> lotId = GeneratedColumn<String>(
    'lot_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentRunIdMeta = const VerificationMeta('parentRunId');
  @override
  late final GeneratedColumn<int> parentRunId = GeneratedColumn<int>(
    'parent_run_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _reversedMeta = const VerificationMeta('reversed');
  @override
  late final GeneratedColumn<bool> reversed = GeneratedColumn<bool>(
    'reversed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("reversed" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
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
    formulaId,
    outputItemId,
    runDate,
    batches,
    outputQty,
    outputUnit,
    outputStockQty,
    plannedStockQty,
    materialCost,
    directCost,
    totalCost,
    standardUnitCost,
    lotId,
    parentRunId,
    notes,
    reversed,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'production_runs';
  @override
  VerificationContext validateIntegrity(Insertable<RunRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('formula_id')) {
      context.handle(_formulaIdMeta, formulaId.isAcceptableOrUnknown(data['formula_id']!, _formulaIdMeta));
    }
    if (data.containsKey('output_item_id')) {
      context.handle(_outputItemIdMeta, outputItemId.isAcceptableOrUnknown(data['output_item_id']!, _outputItemIdMeta));
    } else if (isInserting) {
      context.missing(_outputItemIdMeta);
    }
    if (data.containsKey('run_date')) {
      context.handle(_runDateMeta, runDate.isAcceptableOrUnknown(data['run_date']!, _runDateMeta));
    } else if (isInserting) {
      context.missing(_runDateMeta);
    }
    if (data.containsKey('output_unit')) {
      context.handle(_outputUnitMeta, outputUnit.isAcceptableOrUnknown(data['output_unit']!, _outputUnitMeta));
    } else if (isInserting) {
      context.missing(_outputUnitMeta);
    }
    if (data.containsKey('lot_id')) {
      context.handle(_lotIdMeta, lotId.isAcceptableOrUnknown(data['lot_id']!, _lotIdMeta));
    } else if (isInserting) {
      context.missing(_lotIdMeta);
    }
    if (data.containsKey('parent_run_id')) {
      context.handle(_parentRunIdMeta, parentRunId.isAcceptableOrUnknown(data['parent_run_id']!, _parentRunIdMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('reversed')) {
      context.handle(_reversedMeta, reversed.isAcceptableOrUnknown(data['reversed']!, _reversedMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RunRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RunRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      formulaId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}formula_id']),
      outputItemId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}output_item_id'])!,
      runDate: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}run_date'])!,
      batches: $ProductionRunsTable.$converterbatches.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}batches'])!,
      ),
      outputQty: $ProductionRunsTable.$converteroutputQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}output_qty'])!,
      ),
      outputUnit: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}output_unit'])!,
      outputStockQty: $ProductionRunsTable.$converteroutputStockQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}output_stock_qty'])!,
      ),
      plannedStockQty: $ProductionRunsTable.$converterplannedStockQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}planned_stock_qty'])!,
      ),
      materialCost: $ProductionRunsTable.$convertermaterialCost.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}material_cost'])!,
      ),
      directCost: $ProductionRunsTable.$converterdirectCost.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}direct_cost'])!,
      ),
      totalCost: $ProductionRunsTable.$convertertotalCost.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}total_cost'])!,
      ),
      standardUnitCost: $ProductionRunsTable.$converterstandardUnitCost.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}standard_unit_cost'])!,
      ),
      lotId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}lot_id'])!,
      parentRunId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}parent_run_id']),
      notes: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      reversed: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}reversed'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $ProductionRunsTable createAlias(String alias) {
    return $ProductionRunsTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converterbatches = _r;
  static TypeConverter<Rational, String> $converteroutputQty = _r;
  static TypeConverter<Rational, String> $converteroutputStockQty = _r;
  static TypeConverter<Rational, String> $converterplannedStockQty = _r;
  static TypeConverter<Rational, String> $convertermaterialCost = _r;
  static TypeConverter<Rational, String> $converterdirectCost = _r;
  static TypeConverter<Rational, String> $convertertotalCost = _r;
  static TypeConverter<Rational, String> $converterstandardUnitCost = _r;
}

class RunRow extends DataClass implements Insertable<RunRow> {
  final int id;
  final int? formulaId;
  final int outputItemId;
  final DateTime runDate;
  final Rational batches;

  /// As entered (e.g. 80 pcs or 2.3 kg) and in the item's stock unit.
  final Rational outputQty;
  final String outputUnit;
  final Rational outputStockQty;
  final Rational plannedStockQty;
  final Rational materialCost;
  final Rational directCost;
  final Rational totalCost;
  final Rational standardUnitCost;
  final String lotId;
  final int? parentRunId;
  final String notes;
  final bool reversed;
  final DateTime createdAt;
  const RunRow({
    required this.id,
    this.formulaId,
    required this.outputItemId,
    required this.runDate,
    required this.batches,
    required this.outputQty,
    required this.outputUnit,
    required this.outputStockQty,
    required this.plannedStockQty,
    required this.materialCost,
    required this.directCost,
    required this.totalCost,
    required this.standardUnitCost,
    required this.lotId,
    this.parentRunId,
    required this.notes,
    required this.reversed,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || formulaId != null) {
      map['formula_id'] = Variable<int>(formulaId);
    }
    map['output_item_id'] = Variable<int>(outputItemId);
    map['run_date'] = Variable<DateTime>(runDate);
    {
      map['batches'] = Variable<String>($ProductionRunsTable.$converterbatches.toSql(batches));
    }
    {
      map['output_qty'] = Variable<String>($ProductionRunsTable.$converteroutputQty.toSql(outputQty));
    }
    map['output_unit'] = Variable<String>(outputUnit);
    {
      map['output_stock_qty'] = Variable<String>($ProductionRunsTable.$converteroutputStockQty.toSql(outputStockQty));
    }
    {
      map['planned_stock_qty'] = Variable<String>(
        $ProductionRunsTable.$converterplannedStockQty.toSql(plannedStockQty),
      );
    }
    {
      map['material_cost'] = Variable<String>($ProductionRunsTable.$convertermaterialCost.toSql(materialCost));
    }
    {
      map['direct_cost'] = Variable<String>($ProductionRunsTable.$converterdirectCost.toSql(directCost));
    }
    {
      map['total_cost'] = Variable<String>($ProductionRunsTable.$convertertotalCost.toSql(totalCost));
    }
    {
      map['standard_unit_cost'] = Variable<String>(
        $ProductionRunsTable.$converterstandardUnitCost.toSql(standardUnitCost),
      );
    }
    map['lot_id'] = Variable<String>(lotId);
    if (!nullToAbsent || parentRunId != null) {
      map['parent_run_id'] = Variable<int>(parentRunId);
    }
    map['notes'] = Variable<String>(notes);
    map['reversed'] = Variable<bool>(reversed);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ProductionRunsCompanion toCompanion(bool nullToAbsent) {
    return ProductionRunsCompanion(
      id: Value(id),
      formulaId: formulaId == null && nullToAbsent ? const Value.absent() : Value(formulaId),
      outputItemId: Value(outputItemId),
      runDate: Value(runDate),
      batches: Value(batches),
      outputQty: Value(outputQty),
      outputUnit: Value(outputUnit),
      outputStockQty: Value(outputStockQty),
      plannedStockQty: Value(plannedStockQty),
      materialCost: Value(materialCost),
      directCost: Value(directCost),
      totalCost: Value(totalCost),
      standardUnitCost: Value(standardUnitCost),
      lotId: Value(lotId),
      parentRunId: parentRunId == null && nullToAbsent ? const Value.absent() : Value(parentRunId),
      notes: Value(notes),
      reversed: Value(reversed),
      createdAt: Value(createdAt),
    );
  }

  factory RunRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RunRow(
      id: serializer.fromJson<int>(json['id']),
      formulaId: serializer.fromJson<int?>(json['formulaId']),
      outputItemId: serializer.fromJson<int>(json['outputItemId']),
      runDate: serializer.fromJson<DateTime>(json['runDate']),
      batches: serializer.fromJson<Rational>(json['batches']),
      outputQty: serializer.fromJson<Rational>(json['outputQty']),
      outputUnit: serializer.fromJson<String>(json['outputUnit']),
      outputStockQty: serializer.fromJson<Rational>(json['outputStockQty']),
      plannedStockQty: serializer.fromJson<Rational>(json['plannedStockQty']),
      materialCost: serializer.fromJson<Rational>(json['materialCost']),
      directCost: serializer.fromJson<Rational>(json['directCost']),
      totalCost: serializer.fromJson<Rational>(json['totalCost']),
      standardUnitCost: serializer.fromJson<Rational>(json['standardUnitCost']),
      lotId: serializer.fromJson<String>(json['lotId']),
      parentRunId: serializer.fromJson<int?>(json['parentRunId']),
      notes: serializer.fromJson<String>(json['notes']),
      reversed: serializer.fromJson<bool>(json['reversed']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'formulaId': serializer.toJson<int?>(formulaId),
      'outputItemId': serializer.toJson<int>(outputItemId),
      'runDate': serializer.toJson<DateTime>(runDate),
      'batches': serializer.toJson<Rational>(batches),
      'outputQty': serializer.toJson<Rational>(outputQty),
      'outputUnit': serializer.toJson<String>(outputUnit),
      'outputStockQty': serializer.toJson<Rational>(outputStockQty),
      'plannedStockQty': serializer.toJson<Rational>(plannedStockQty),
      'materialCost': serializer.toJson<Rational>(materialCost),
      'directCost': serializer.toJson<Rational>(directCost),
      'totalCost': serializer.toJson<Rational>(totalCost),
      'standardUnitCost': serializer.toJson<Rational>(standardUnitCost),
      'lotId': serializer.toJson<String>(lotId),
      'parentRunId': serializer.toJson<int?>(parentRunId),
      'notes': serializer.toJson<String>(notes),
      'reversed': serializer.toJson<bool>(reversed),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  RunRow copyWith({
    int? id,
    Value<int?> formulaId = const Value.absent(),
    int? outputItemId,
    DateTime? runDate,
    Rational? batches,
    Rational? outputQty,
    String? outputUnit,
    Rational? outputStockQty,
    Rational? plannedStockQty,
    Rational? materialCost,
    Rational? directCost,
    Rational? totalCost,
    Rational? standardUnitCost,
    String? lotId,
    Value<int?> parentRunId = const Value.absent(),
    String? notes,
    bool? reversed,
    DateTime? createdAt,
  }) => RunRow(
    id: id ?? this.id,
    formulaId: formulaId.present ? formulaId.value : this.formulaId,
    outputItemId: outputItemId ?? this.outputItemId,
    runDate: runDate ?? this.runDate,
    batches: batches ?? this.batches,
    outputQty: outputQty ?? this.outputQty,
    outputUnit: outputUnit ?? this.outputUnit,
    outputStockQty: outputStockQty ?? this.outputStockQty,
    plannedStockQty: plannedStockQty ?? this.plannedStockQty,
    materialCost: materialCost ?? this.materialCost,
    directCost: directCost ?? this.directCost,
    totalCost: totalCost ?? this.totalCost,
    standardUnitCost: standardUnitCost ?? this.standardUnitCost,
    lotId: lotId ?? this.lotId,
    parentRunId: parentRunId.present ? parentRunId.value : this.parentRunId,
    notes: notes ?? this.notes,
    reversed: reversed ?? this.reversed,
    createdAt: createdAt ?? this.createdAt,
  );
  RunRow copyWithCompanion(ProductionRunsCompanion data) {
    return RunRow(
      id: data.id.present ? data.id.value : this.id,
      formulaId: data.formulaId.present ? data.formulaId.value : this.formulaId,
      outputItemId: data.outputItemId.present ? data.outputItemId.value : this.outputItemId,
      runDate: data.runDate.present ? data.runDate.value : this.runDate,
      batches: data.batches.present ? data.batches.value : this.batches,
      outputQty: data.outputQty.present ? data.outputQty.value : this.outputQty,
      outputUnit: data.outputUnit.present ? data.outputUnit.value : this.outputUnit,
      outputStockQty: data.outputStockQty.present ? data.outputStockQty.value : this.outputStockQty,
      plannedStockQty: data.plannedStockQty.present ? data.plannedStockQty.value : this.plannedStockQty,
      materialCost: data.materialCost.present ? data.materialCost.value : this.materialCost,
      directCost: data.directCost.present ? data.directCost.value : this.directCost,
      totalCost: data.totalCost.present ? data.totalCost.value : this.totalCost,
      standardUnitCost: data.standardUnitCost.present ? data.standardUnitCost.value : this.standardUnitCost,
      lotId: data.lotId.present ? data.lotId.value : this.lotId,
      parentRunId: data.parentRunId.present ? data.parentRunId.value : this.parentRunId,
      notes: data.notes.present ? data.notes.value : this.notes,
      reversed: data.reversed.present ? data.reversed.value : this.reversed,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RunRow(')
          ..write('id: $id, ')
          ..write('formulaId: $formulaId, ')
          ..write('outputItemId: $outputItemId, ')
          ..write('runDate: $runDate, ')
          ..write('batches: $batches, ')
          ..write('outputQty: $outputQty, ')
          ..write('outputUnit: $outputUnit, ')
          ..write('outputStockQty: $outputStockQty, ')
          ..write('plannedStockQty: $plannedStockQty, ')
          ..write('materialCost: $materialCost, ')
          ..write('directCost: $directCost, ')
          ..write('totalCost: $totalCost, ')
          ..write('standardUnitCost: $standardUnitCost, ')
          ..write('lotId: $lotId, ')
          ..write('parentRunId: $parentRunId, ')
          ..write('notes: $notes, ')
          ..write('reversed: $reversed, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    formulaId,
    outputItemId,
    runDate,
    batches,
    outputQty,
    outputUnit,
    outputStockQty,
    plannedStockQty,
    materialCost,
    directCost,
    totalCost,
    standardUnitCost,
    lotId,
    parentRunId,
    notes,
    reversed,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RunRow &&
          other.id == this.id &&
          other.formulaId == this.formulaId &&
          other.outputItemId == this.outputItemId &&
          other.runDate == this.runDate &&
          other.batches == this.batches &&
          other.outputQty == this.outputQty &&
          other.outputUnit == this.outputUnit &&
          other.outputStockQty == this.outputStockQty &&
          other.plannedStockQty == this.plannedStockQty &&
          other.materialCost == this.materialCost &&
          other.directCost == this.directCost &&
          other.totalCost == this.totalCost &&
          other.standardUnitCost == this.standardUnitCost &&
          other.lotId == this.lotId &&
          other.parentRunId == this.parentRunId &&
          other.notes == this.notes &&
          other.reversed == this.reversed &&
          other.createdAt == this.createdAt);
}

class ProductionRunsCompanion extends UpdateCompanion<RunRow> {
  final Value<int> id;
  final Value<int?> formulaId;
  final Value<int> outputItemId;
  final Value<DateTime> runDate;
  final Value<Rational> batches;
  final Value<Rational> outputQty;
  final Value<String> outputUnit;
  final Value<Rational> outputStockQty;
  final Value<Rational> plannedStockQty;
  final Value<Rational> materialCost;
  final Value<Rational> directCost;
  final Value<Rational> totalCost;
  final Value<Rational> standardUnitCost;
  final Value<String> lotId;
  final Value<int?> parentRunId;
  final Value<String> notes;
  final Value<bool> reversed;
  final Value<DateTime> createdAt;
  const ProductionRunsCompanion({
    this.id = const Value.absent(),
    this.formulaId = const Value.absent(),
    this.outputItemId = const Value.absent(),
    this.runDate = const Value.absent(),
    this.batches = const Value.absent(),
    this.outputQty = const Value.absent(),
    this.outputUnit = const Value.absent(),
    this.outputStockQty = const Value.absent(),
    this.plannedStockQty = const Value.absent(),
    this.materialCost = const Value.absent(),
    this.directCost = const Value.absent(),
    this.totalCost = const Value.absent(),
    this.standardUnitCost = const Value.absent(),
    this.lotId = const Value.absent(),
    this.parentRunId = const Value.absent(),
    this.notes = const Value.absent(),
    this.reversed = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ProductionRunsCompanion.insert({
    this.id = const Value.absent(),
    this.formulaId = const Value.absent(),
    required int outputItemId,
    required DateTime runDate,
    required Rational batches,
    required Rational outputQty,
    required String outputUnit,
    required Rational outputStockQty,
    required Rational plannedStockQty,
    required Rational materialCost,
    required Rational directCost,
    required Rational totalCost,
    required Rational standardUnitCost,
    required String lotId,
    this.parentRunId = const Value.absent(),
    this.notes = const Value.absent(),
    this.reversed = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : outputItemId = Value(outputItemId),
       runDate = Value(runDate),
       batches = Value(batches),
       outputQty = Value(outputQty),
       outputUnit = Value(outputUnit),
       outputStockQty = Value(outputStockQty),
       plannedStockQty = Value(plannedStockQty),
       materialCost = Value(materialCost),
       directCost = Value(directCost),
       totalCost = Value(totalCost),
       standardUnitCost = Value(standardUnitCost),
       lotId = Value(lotId);
  static Insertable<RunRow> custom({
    Expression<int>? id,
    Expression<int>? formulaId,
    Expression<int>? outputItemId,
    Expression<DateTime>? runDate,
    Expression<String>? batches,
    Expression<String>? outputQty,
    Expression<String>? outputUnit,
    Expression<String>? outputStockQty,
    Expression<String>? plannedStockQty,
    Expression<String>? materialCost,
    Expression<String>? directCost,
    Expression<String>? totalCost,
    Expression<String>? standardUnitCost,
    Expression<String>? lotId,
    Expression<int>? parentRunId,
    Expression<String>? notes,
    Expression<bool>? reversed,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (formulaId != null) 'formula_id': formulaId,
      if (outputItemId != null) 'output_item_id': outputItemId,
      if (runDate != null) 'run_date': runDate,
      if (batches != null) 'batches': batches,
      if (outputQty != null) 'output_qty': outputQty,
      if (outputUnit != null) 'output_unit': outputUnit,
      if (outputStockQty != null) 'output_stock_qty': outputStockQty,
      if (plannedStockQty != null) 'planned_stock_qty': plannedStockQty,
      if (materialCost != null) 'material_cost': materialCost,
      if (directCost != null) 'direct_cost': directCost,
      if (totalCost != null) 'total_cost': totalCost,
      if (standardUnitCost != null) 'standard_unit_cost': standardUnitCost,
      if (lotId != null) 'lot_id': lotId,
      if (parentRunId != null) 'parent_run_id': parentRunId,
      if (notes != null) 'notes': notes,
      if (reversed != null) 'reversed': reversed,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ProductionRunsCompanion copyWith({
    Value<int>? id,
    Value<int?>? formulaId,
    Value<int>? outputItemId,
    Value<DateTime>? runDate,
    Value<Rational>? batches,
    Value<Rational>? outputQty,
    Value<String>? outputUnit,
    Value<Rational>? outputStockQty,
    Value<Rational>? plannedStockQty,
    Value<Rational>? materialCost,
    Value<Rational>? directCost,
    Value<Rational>? totalCost,
    Value<Rational>? standardUnitCost,
    Value<String>? lotId,
    Value<int?>? parentRunId,
    Value<String>? notes,
    Value<bool>? reversed,
    Value<DateTime>? createdAt,
  }) {
    return ProductionRunsCompanion(
      id: id ?? this.id,
      formulaId: formulaId ?? this.formulaId,
      outputItemId: outputItemId ?? this.outputItemId,
      runDate: runDate ?? this.runDate,
      batches: batches ?? this.batches,
      outputQty: outputQty ?? this.outputQty,
      outputUnit: outputUnit ?? this.outputUnit,
      outputStockQty: outputStockQty ?? this.outputStockQty,
      plannedStockQty: plannedStockQty ?? this.plannedStockQty,
      materialCost: materialCost ?? this.materialCost,
      directCost: directCost ?? this.directCost,
      totalCost: totalCost ?? this.totalCost,
      standardUnitCost: standardUnitCost ?? this.standardUnitCost,
      lotId: lotId ?? this.lotId,
      parentRunId: parentRunId ?? this.parentRunId,
      notes: notes ?? this.notes,
      reversed: reversed ?? this.reversed,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (formulaId.present) {
      map['formula_id'] = Variable<int>(formulaId.value);
    }
    if (outputItemId.present) {
      map['output_item_id'] = Variable<int>(outputItemId.value);
    }
    if (runDate.present) {
      map['run_date'] = Variable<DateTime>(runDate.value);
    }
    if (batches.present) {
      map['batches'] = Variable<String>($ProductionRunsTable.$converterbatches.toSql(batches.value));
    }
    if (outputQty.present) {
      map['output_qty'] = Variable<String>($ProductionRunsTable.$converteroutputQty.toSql(outputQty.value));
    }
    if (outputUnit.present) {
      map['output_unit'] = Variable<String>(outputUnit.value);
    }
    if (outputStockQty.present) {
      map['output_stock_qty'] = Variable<String>(
        $ProductionRunsTable.$converteroutputStockQty.toSql(outputStockQty.value),
      );
    }
    if (plannedStockQty.present) {
      map['planned_stock_qty'] = Variable<String>(
        $ProductionRunsTable.$converterplannedStockQty.toSql(plannedStockQty.value),
      );
    }
    if (materialCost.present) {
      map['material_cost'] = Variable<String>($ProductionRunsTable.$convertermaterialCost.toSql(materialCost.value));
    }
    if (directCost.present) {
      map['direct_cost'] = Variable<String>($ProductionRunsTable.$converterdirectCost.toSql(directCost.value));
    }
    if (totalCost.present) {
      map['total_cost'] = Variable<String>($ProductionRunsTable.$convertertotalCost.toSql(totalCost.value));
    }
    if (standardUnitCost.present) {
      map['standard_unit_cost'] = Variable<String>(
        $ProductionRunsTable.$converterstandardUnitCost.toSql(standardUnitCost.value),
      );
    }
    if (lotId.present) {
      map['lot_id'] = Variable<String>(lotId.value);
    }
    if (parentRunId.present) {
      map['parent_run_id'] = Variable<int>(parentRunId.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (reversed.present) {
      map['reversed'] = Variable<bool>(reversed.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductionRunsCompanion(')
          ..write('id: $id, ')
          ..write('formulaId: $formulaId, ')
          ..write('outputItemId: $outputItemId, ')
          ..write('runDate: $runDate, ')
          ..write('batches: $batches, ')
          ..write('outputQty: $outputQty, ')
          ..write('outputUnit: $outputUnit, ')
          ..write('outputStockQty: $outputStockQty, ')
          ..write('plannedStockQty: $plannedStockQty, ')
          ..write('materialCost: $materialCost, ')
          ..write('directCost: $directCost, ')
          ..write('totalCost: $totalCost, ')
          ..write('standardUnitCost: $standardUnitCost, ')
          ..write('lotId: $lotId, ')
          ..write('parentRunId: $parentRunId, ')
          ..write('notes: $notes, ')
          ..write('reversed: $reversed, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ProductionRunLinesTable extends ProductionRunLines with TableInfo<$ProductionRunLinesTable, RunLineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductionRunLinesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<int> runId = GeneratedColumn<int>(
    'run_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES production_runs (id)'),
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES items (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> plannedQty = GeneratedColumn<String>(
    'planned_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunLinesTable.$converterplannedQty);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> actualQty = GeneratedColumn<String>(
    'actual_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunLinesTable.$converteractualQty);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> plannedUnitCost = GeneratedColumn<String>(
    'planned_unit_cost',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunLinesTable.$converterplannedUnitCost);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> actualCost = GeneratedColumn<String>(
    'actual_cost',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ProductionRunLinesTable.$converteractualCost);
  @override
  List<GeneratedColumn> get $columns => [id, runId, itemId, plannedQty, actualQty, plannedUnitCost, actualCost];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'production_run_lines';
  @override
  VerificationContext validateIntegrity(Insertable<RunLineRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('run_id')) {
      context.handle(_runIdMeta, runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta));
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RunLineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RunLineRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      runId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}run_id'])!,
      itemId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}item_id'])!,
      plannedQty: $ProductionRunLinesTable.$converterplannedQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}planned_qty'])!,
      ),
      actualQty: $ProductionRunLinesTable.$converteractualQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}actual_qty'])!,
      ),
      plannedUnitCost: $ProductionRunLinesTable.$converterplannedUnitCost.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}planned_unit_cost'])!,
      ),
      actualCost: $ProductionRunLinesTable.$converteractualCost.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}actual_cost'])!,
      ),
    );
  }

  @override
  $ProductionRunLinesTable createAlias(String alias) {
    return $ProductionRunLinesTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converterplannedQty = _r;
  static TypeConverter<Rational, String> $converteractualQty = _r;
  static TypeConverter<Rational, String> $converterplannedUnitCost = _r;
  static TypeConverter<Rational, String> $converteractualCost = _r;
}

class RunLineRow extends DataClass implements Insertable<RunLineRow> {
  final int id;
  final int runId;
  final int itemId;
  final Rational plannedQty;
  final Rational actualQty;
  final Rational plannedUnitCost;
  final Rational actualCost;
  const RunLineRow({
    required this.id,
    required this.runId,
    required this.itemId,
    required this.plannedQty,
    required this.actualQty,
    required this.plannedUnitCost,
    required this.actualCost,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['run_id'] = Variable<int>(runId);
    map['item_id'] = Variable<int>(itemId);
    {
      map['planned_qty'] = Variable<String>($ProductionRunLinesTable.$converterplannedQty.toSql(plannedQty));
    }
    {
      map['actual_qty'] = Variable<String>($ProductionRunLinesTable.$converteractualQty.toSql(actualQty));
    }
    {
      map['planned_unit_cost'] = Variable<String>(
        $ProductionRunLinesTable.$converterplannedUnitCost.toSql(plannedUnitCost),
      );
    }
    {
      map['actual_cost'] = Variable<String>($ProductionRunLinesTable.$converteractualCost.toSql(actualCost));
    }
    return map;
  }

  ProductionRunLinesCompanion toCompanion(bool nullToAbsent) {
    return ProductionRunLinesCompanion(
      id: Value(id),
      runId: Value(runId),
      itemId: Value(itemId),
      plannedQty: Value(plannedQty),
      actualQty: Value(actualQty),
      plannedUnitCost: Value(plannedUnitCost),
      actualCost: Value(actualCost),
    );
  }

  factory RunLineRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RunLineRow(
      id: serializer.fromJson<int>(json['id']),
      runId: serializer.fromJson<int>(json['runId']),
      itemId: serializer.fromJson<int>(json['itemId']),
      plannedQty: serializer.fromJson<Rational>(json['plannedQty']),
      actualQty: serializer.fromJson<Rational>(json['actualQty']),
      plannedUnitCost: serializer.fromJson<Rational>(json['plannedUnitCost']),
      actualCost: serializer.fromJson<Rational>(json['actualCost']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'runId': serializer.toJson<int>(runId),
      'itemId': serializer.toJson<int>(itemId),
      'plannedQty': serializer.toJson<Rational>(plannedQty),
      'actualQty': serializer.toJson<Rational>(actualQty),
      'plannedUnitCost': serializer.toJson<Rational>(plannedUnitCost),
      'actualCost': serializer.toJson<Rational>(actualCost),
    };
  }

  RunLineRow copyWith({
    int? id,
    int? runId,
    int? itemId,
    Rational? plannedQty,
    Rational? actualQty,
    Rational? plannedUnitCost,
    Rational? actualCost,
  }) => RunLineRow(
    id: id ?? this.id,
    runId: runId ?? this.runId,
    itemId: itemId ?? this.itemId,
    plannedQty: plannedQty ?? this.plannedQty,
    actualQty: actualQty ?? this.actualQty,
    plannedUnitCost: plannedUnitCost ?? this.plannedUnitCost,
    actualCost: actualCost ?? this.actualCost,
  );
  RunLineRow copyWithCompanion(ProductionRunLinesCompanion data) {
    return RunLineRow(
      id: data.id.present ? data.id.value : this.id,
      runId: data.runId.present ? data.runId.value : this.runId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      plannedQty: data.plannedQty.present ? data.plannedQty.value : this.plannedQty,
      actualQty: data.actualQty.present ? data.actualQty.value : this.actualQty,
      plannedUnitCost: data.plannedUnitCost.present ? data.plannedUnitCost.value : this.plannedUnitCost,
      actualCost: data.actualCost.present ? data.actualCost.value : this.actualCost,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RunLineRow(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('itemId: $itemId, ')
          ..write('plannedQty: $plannedQty, ')
          ..write('actualQty: $actualQty, ')
          ..write('plannedUnitCost: $plannedUnitCost, ')
          ..write('actualCost: $actualCost')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, runId, itemId, plannedQty, actualQty, plannedUnitCost, actualCost);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RunLineRow &&
          other.id == this.id &&
          other.runId == this.runId &&
          other.itemId == this.itemId &&
          other.plannedQty == this.plannedQty &&
          other.actualQty == this.actualQty &&
          other.plannedUnitCost == this.plannedUnitCost &&
          other.actualCost == this.actualCost);
}

class ProductionRunLinesCompanion extends UpdateCompanion<RunLineRow> {
  final Value<int> id;
  final Value<int> runId;
  final Value<int> itemId;
  final Value<Rational> plannedQty;
  final Value<Rational> actualQty;
  final Value<Rational> plannedUnitCost;
  final Value<Rational> actualCost;
  const ProductionRunLinesCompanion({
    this.id = const Value.absent(),
    this.runId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.plannedQty = const Value.absent(),
    this.actualQty = const Value.absent(),
    this.plannedUnitCost = const Value.absent(),
    this.actualCost = const Value.absent(),
  });
  ProductionRunLinesCompanion.insert({
    this.id = const Value.absent(),
    required int runId,
    required int itemId,
    required Rational plannedQty,
    required Rational actualQty,
    required Rational plannedUnitCost,
    required Rational actualCost,
  }) : runId = Value(runId),
       itemId = Value(itemId),
       plannedQty = Value(plannedQty),
       actualQty = Value(actualQty),
       plannedUnitCost = Value(plannedUnitCost),
       actualCost = Value(actualCost);
  static Insertable<RunLineRow> custom({
    Expression<int>? id,
    Expression<int>? runId,
    Expression<int>? itemId,
    Expression<String>? plannedQty,
    Expression<String>? actualQty,
    Expression<String>? plannedUnitCost,
    Expression<String>? actualCost,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (runId != null) 'run_id': runId,
      if (itemId != null) 'item_id': itemId,
      if (plannedQty != null) 'planned_qty': plannedQty,
      if (actualQty != null) 'actual_qty': actualQty,
      if (plannedUnitCost != null) 'planned_unit_cost': plannedUnitCost,
      if (actualCost != null) 'actual_cost': actualCost,
    });
  }

  ProductionRunLinesCompanion copyWith({
    Value<int>? id,
    Value<int>? runId,
    Value<int>? itemId,
    Value<Rational>? plannedQty,
    Value<Rational>? actualQty,
    Value<Rational>? plannedUnitCost,
    Value<Rational>? actualCost,
  }) {
    return ProductionRunLinesCompanion(
      id: id ?? this.id,
      runId: runId ?? this.runId,
      itemId: itemId ?? this.itemId,
      plannedQty: plannedQty ?? this.plannedQty,
      actualQty: actualQty ?? this.actualQty,
      plannedUnitCost: plannedUnitCost ?? this.plannedUnitCost,
      actualCost: actualCost ?? this.actualCost,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (runId.present) {
      map['run_id'] = Variable<int>(runId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (plannedQty.present) {
      map['planned_qty'] = Variable<String>($ProductionRunLinesTable.$converterplannedQty.toSql(plannedQty.value));
    }
    if (actualQty.present) {
      map['actual_qty'] = Variable<String>($ProductionRunLinesTable.$converteractualQty.toSql(actualQty.value));
    }
    if (plannedUnitCost.present) {
      map['planned_unit_cost'] = Variable<String>(
        $ProductionRunLinesTable.$converterplannedUnitCost.toSql(plannedUnitCost.value),
      );
    }
    if (actualCost.present) {
      map['actual_cost'] = Variable<String>($ProductionRunLinesTable.$converteractualCost.toSql(actualCost.value));
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductionRunLinesCompanion(')
          ..write('id: $id, ')
          ..write('runId: $runId, ')
          ..write('itemId: $itemId, ')
          ..write('plannedQty: $plannedQty, ')
          ..write('actualQty: $actualQty, ')
          ..write('plannedUnitCost: $plannedUnitCost, ')
          ..write('actualCost: $actualCost')
          ..write(')'))
        .toString();
  }
}

class $CustomersTable extends Customers with TableInfo<$CustomersTable, CustomerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 120),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _gstinMeta = const VerificationMeta('gstin');
  @override
  late final GeneratedColumn<String> gstin = GeneratedColumn<String>(
    'gstin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stateCodeMeta = const VerificationMeta('stateCode');
  @override
  late final GeneratedColumn<String> stateCode = GeneratedColumn<String>(
    'state_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<CustomerType, String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<CustomerType>($CustomersTable.$convertertype);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta('archived');
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("archived" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> openingDue = GeneratedColumn<String>(
    'opening_due',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0'),
  ).withConverter<Rational>($CustomersTable.$converteropeningDue);
  @override
  List<GeneratedColumn> get $columns => [id, name, phone, gstin, stateCode, address, type, notes, archived, openingDue];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'customers';
  @override
  VerificationContext validateIntegrity(Insertable<CustomerRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(_phoneMeta, phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta));
    }
    if (data.containsKey('gstin')) {
      context.handle(_gstinMeta, gstin.isAcceptableOrUnknown(data['gstin']!, _gstinMeta));
    }
    if (data.containsKey('state_code')) {
      context.handle(_stateCodeMeta, stateCode.isAcceptableOrUnknown(data['state_code']!, _stateCodeMeta));
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta, address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('archived')) {
      context.handle(_archivedMeta, archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomerRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      phone: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}phone'])!,
      gstin: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gstin']),
      stateCode: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}state_code']),
      address: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}address'])!,
      type: $CustomersTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      ),
      notes: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      archived: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}archived'])!,
      openingDue: $CustomersTable.$converteropeningDue.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}opening_due'])!,
      ),
    );
  }

  @override
  $CustomersTable createAlias(String alias) {
    return $CustomersTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CustomerType, String, String> $convertertype = const EnumNameConverter<CustomerType>(
    CustomerType.values,
  );
  static TypeConverter<Rational, String> $converteropeningDue = _r;
}

class CustomerRow extends DataClass implements Insertable<CustomerRow> {
  final int id;
  final String name;
  final String phone;
  final String? gstin;
  final String? stateCode;
  final String address;
  final CustomerType type;
  final String notes;
  final bool archived;

  /// Amount the customer already owed before using Rieki (schema v11).
  final Rational openingDue;
  const CustomerRow({
    required this.id,
    required this.name,
    required this.phone,
    this.gstin,
    this.stateCode,
    required this.address,
    required this.type,
    required this.notes,
    required this.archived,
    required this.openingDue,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['phone'] = Variable<String>(phone);
    if (!nullToAbsent || gstin != null) {
      map['gstin'] = Variable<String>(gstin);
    }
    if (!nullToAbsent || stateCode != null) {
      map['state_code'] = Variable<String>(stateCode);
    }
    map['address'] = Variable<String>(address);
    {
      map['type'] = Variable<String>($CustomersTable.$convertertype.toSql(type));
    }
    map['notes'] = Variable<String>(notes);
    map['archived'] = Variable<bool>(archived);
    {
      map['opening_due'] = Variable<String>($CustomersTable.$converteropeningDue.toSql(openingDue));
    }
    return map;
  }

  CustomersCompanion toCompanion(bool nullToAbsent) {
    return CustomersCompanion(
      id: Value(id),
      name: Value(name),
      phone: Value(phone),
      gstin: gstin == null && nullToAbsent ? const Value.absent() : Value(gstin),
      stateCode: stateCode == null && nullToAbsent ? const Value.absent() : Value(stateCode),
      address: Value(address),
      type: Value(type),
      notes: Value(notes),
      archived: Value(archived),
      openingDue: Value(openingDue),
    );
  }

  factory CustomerRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomerRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String>(json['phone']),
      gstin: serializer.fromJson<String?>(json['gstin']),
      stateCode: serializer.fromJson<String?>(json['stateCode']),
      address: serializer.fromJson<String>(json['address']),
      type: $CustomersTable.$convertertype.fromJson(serializer.fromJson<String>(json['type'])),
      notes: serializer.fromJson<String>(json['notes']),
      archived: serializer.fromJson<bool>(json['archived']),
      openingDue: serializer.fromJson<Rational>(json['openingDue']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String>(phone),
      'gstin': serializer.toJson<String?>(gstin),
      'stateCode': serializer.toJson<String?>(stateCode),
      'address': serializer.toJson<String>(address),
      'type': serializer.toJson<String>($CustomersTable.$convertertype.toJson(type)),
      'notes': serializer.toJson<String>(notes),
      'archived': serializer.toJson<bool>(archived),
      'openingDue': serializer.toJson<Rational>(openingDue),
    };
  }

  CustomerRow copyWith({
    int? id,
    String? name,
    String? phone,
    Value<String?> gstin = const Value.absent(),
    Value<String?> stateCode = const Value.absent(),
    String? address,
    CustomerType? type,
    String? notes,
    bool? archived,
    Rational? openingDue,
  }) => CustomerRow(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    gstin: gstin.present ? gstin.value : this.gstin,
    stateCode: stateCode.present ? stateCode.value : this.stateCode,
    address: address ?? this.address,
    type: type ?? this.type,
    notes: notes ?? this.notes,
    archived: archived ?? this.archived,
    openingDue: openingDue ?? this.openingDue,
  );
  CustomerRow copyWithCompanion(CustomersCompanion data) {
    return CustomerRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      gstin: data.gstin.present ? data.gstin.value : this.gstin,
      stateCode: data.stateCode.present ? data.stateCode.value : this.stateCode,
      address: data.address.present ? data.address.value : this.address,
      type: data.type.present ? data.type.value : this.type,
      notes: data.notes.present ? data.notes.value : this.notes,
      archived: data.archived.present ? data.archived.value : this.archived,
      openingDue: data.openingDue.present ? data.openingDue.value : this.openingDue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomerRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('gstin: $gstin, ')
          ..write('stateCode: $stateCode, ')
          ..write('address: $address, ')
          ..write('type: $type, ')
          ..write('notes: $notes, ')
          ..write('archived: $archived, ')
          ..write('openingDue: $openingDue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, phone, gstin, stateCode, address, type, notes, archived, openingDue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomerRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.gstin == this.gstin &&
          other.stateCode == this.stateCode &&
          other.address == this.address &&
          other.type == this.type &&
          other.notes == this.notes &&
          other.archived == this.archived &&
          other.openingDue == this.openingDue);
}

class CustomersCompanion extends UpdateCompanion<CustomerRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> phone;
  final Value<String?> gstin;
  final Value<String?> stateCode;
  final Value<String> address;
  final Value<CustomerType> type;
  final Value<String> notes;
  final Value<bool> archived;
  final Value<Rational> openingDue;
  const CustomersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.gstin = const Value.absent(),
    this.stateCode = const Value.absent(),
    this.address = const Value.absent(),
    this.type = const Value.absent(),
    this.notes = const Value.absent(),
    this.archived = const Value.absent(),
    this.openingDue = const Value.absent(),
  });
  CustomersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.phone = const Value.absent(),
    this.gstin = const Value.absent(),
    this.stateCode = const Value.absent(),
    this.address = const Value.absent(),
    required CustomerType type,
    this.notes = const Value.absent(),
    this.archived = const Value.absent(),
    this.openingDue = const Value.absent(),
  }) : name = Value(name),
       type = Value(type);
  static Insertable<CustomerRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? gstin,
    Expression<String>? stateCode,
    Expression<String>? address,
    Expression<String>? type,
    Expression<String>? notes,
    Expression<bool>? archived,
    Expression<String>? openingDue,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (gstin != null) 'gstin': gstin,
      if (stateCode != null) 'state_code': stateCode,
      if (address != null) 'address': address,
      if (type != null) 'type': type,
      if (notes != null) 'notes': notes,
      if (archived != null) 'archived': archived,
      if (openingDue != null) 'opening_due': openingDue,
    });
  }

  CustomersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? phone,
    Value<String?>? gstin,
    Value<String?>? stateCode,
    Value<String>? address,
    Value<CustomerType>? type,
    Value<String>? notes,
    Value<bool>? archived,
    Value<Rational>? openingDue,
  }) {
    return CustomersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      gstin: gstin ?? this.gstin,
      stateCode: stateCode ?? this.stateCode,
      address: address ?? this.address,
      type: type ?? this.type,
      notes: notes ?? this.notes,
      archived: archived ?? this.archived,
      openingDue: openingDue ?? this.openingDue,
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
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (gstin.present) {
      map['gstin'] = Variable<String>(gstin.value);
    }
    if (stateCode.present) {
      map['state_code'] = Variable<String>(stateCode.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (type.present) {
      map['type'] = Variable<String>($CustomersTable.$convertertype.toSql(type.value));
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (openingDue.present) {
      map['opening_due'] = Variable<String>($CustomersTable.$converteropeningDue.toSql(openingDue.value));
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('gstin: $gstin, ')
          ..write('stateCode: $stateCode, ')
          ..write('address: $address, ')
          ..write('type: $type, ')
          ..write('notes: $notes, ')
          ..write('archived: $archived, ')
          ..write('openingDue: $openingDue')
          ..write(')'))
        .toString();
  }
}

class $SalesTable extends Sales with TableInfo<$SalesTable, SaleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SalesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _invoiceNoMeta = const VerificationMeta('invoiceNo');
  @override
  late final GeneratedColumn<String> invoiceNo = GeneratedColumn<String>(
    'invoice_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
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
  static const VerificationMeta _customerIdMeta = const VerificationMeta('customerId');
  @override
  late final GeneratedColumn<int> customerId = GeneratedColumn<int>(
    'customer_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES customers (id)'),
  );
  static const VerificationMeta _customerNameMeta = const VerificationMeta('customerName');
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
    'customer_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Walk-in customer'),
  );
  static const VerificationMeta _customerGstinMeta = const VerificationMeta('customerGstin');
  @override
  late final GeneratedColumn<String> customerGstin = GeneratedColumn<String>(
    'customer_gstin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _placeOfSupplyMeta = const VerificationMeta('placeOfSupply');
  @override
  late final GeneratedColumn<String> placeOfSupply = GeneratedColumn<String>(
    'place_of_supply',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _interStateMeta = const VerificationMeta('interState');
  @override
  late final GeneratedColumn<bool> interState = GeneratedColumn<bool>(
    'inter_state',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("inter_state" IN (0, 1))'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<SaleChannel, String> channel = GeneratedColumn<String>(
    'channel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<SaleChannel>($SalesTable.$converterchannel);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> taxable = GeneratedColumn<String>(
    'taxable',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SalesTable.$convertertaxable);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> cgst = GeneratedColumn<String>(
    'cgst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SalesTable.$convertercgst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> sgst = GeneratedColumn<String>(
    'sgst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SalesTable.$convertersgst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> igst = GeneratedColumn<String>(
    'igst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SalesTable.$converterigst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> roundOff = GeneratedColumn<String>(
    'round_off',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SalesTable.$converterroundOff);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> total = GeneratedColumn<String>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SalesTable.$convertertotal);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> costOfGoods = GeneratedColumn<String>(
    'cost_of_goods',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SalesTable.$convertercostOfGoods);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _cancelledMeta = const VerificationMeta('cancelled');
  @override
  late final GeneratedColumn<bool> cancelled = GeneratedColumn<bool>(
    'cancelled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("cancelled" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _channelNameMeta = const VerificationMeta('channelName');
  @override
  late final GeneratedColumn<String> channelName = GeneratedColumn<String>(
    'channel_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Counter'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> commission = GeneratedColumn<String>(
    'commission',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0'),
  ).withConverter<Rational>($SalesTable.$convertercommission);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    invoiceNo,
    date,
    customerId,
    customerName,
    customerGstin,
    placeOfSupply,
    interState,
    channel,
    taxable,
    cgst,
    sgst,
    igst,
    roundOff,
    total,
    costOfGoods,
    notes,
    cancelled,
    createdAt,
    channelName,
    commission,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sales';
  @override
  VerificationContext validateIntegrity(Insertable<SaleRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('invoice_no')) {
      context.handle(_invoiceNoMeta, invoiceNo.isAcceptableOrUnknown(data['invoice_no']!, _invoiceNoMeta));
    } else if (isInserting) {
      context.missing(_invoiceNoMeta);
    }
    if (data.containsKey('date')) {
      context.handle(_dateMeta, date.isAcceptableOrUnknown(data['date']!, _dateMeta));
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(_customerIdMeta, customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta));
    }
    if (data.containsKey('customer_name')) {
      context.handle(_customerNameMeta, customerName.isAcceptableOrUnknown(data['customer_name']!, _customerNameMeta));
    }
    if (data.containsKey('customer_gstin')) {
      context.handle(
        _customerGstinMeta,
        customerGstin.isAcceptableOrUnknown(data['customer_gstin']!, _customerGstinMeta),
      );
    }
    if (data.containsKey('place_of_supply')) {
      context.handle(
        _placeOfSupplyMeta,
        placeOfSupply.isAcceptableOrUnknown(data['place_of_supply']!, _placeOfSupplyMeta),
      );
    } else if (isInserting) {
      context.missing(_placeOfSupplyMeta);
    }
    if (data.containsKey('inter_state')) {
      context.handle(_interStateMeta, interState.isAcceptableOrUnknown(data['inter_state']!, _interStateMeta));
    } else if (isInserting) {
      context.missing(_interStateMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(_notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('cancelled')) {
      context.handle(_cancelledMeta, cancelled.isAcceptableOrUnknown(data['cancelled']!, _cancelledMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('channel_name')) {
      context.handle(_channelNameMeta, channelName.isAcceptableOrUnknown(data['channel_name']!, _channelNameMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SaleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SaleRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      invoiceNo: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}invoice_no'])!,
      date: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}date'])!,
      customerId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}customer_id']),
      customerName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}customer_name'])!,
      customerGstin: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}customer_gstin']),
      placeOfSupply: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}place_of_supply'])!,
      interState: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}inter_state'])!,
      channel: $SalesTable.$converterchannel.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}channel'])!,
      ),
      taxable: $SalesTable.$convertertaxable.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}taxable'])!,
      ),
      cgst: $SalesTable.$convertercgst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}cgst'])!,
      ),
      sgst: $SalesTable.$convertersgst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sgst'])!,
      ),
      igst: $SalesTable.$converterigst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}igst'])!,
      ),
      roundOff: $SalesTable.$converterroundOff.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}round_off'])!,
      ),
      total: $SalesTable.$convertertotal.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}total'])!,
      ),
      costOfGoods: $SalesTable.$convertercostOfGoods.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}cost_of_goods'])!,
      ),
      notes: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      cancelled: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}cancelled'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      channelName: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}channel_name'])!,
      commission: $SalesTable.$convertercommission.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}commission'])!,
      ),
    );
  }

  @override
  $SalesTable createAlias(String alias) {
    return $SalesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SaleChannel, String, String> $converterchannel = const EnumNameConverter<SaleChannel>(
    SaleChannel.values,
  );
  static TypeConverter<Rational, String> $convertertaxable = _r;
  static TypeConverter<Rational, String> $convertercgst = _r;
  static TypeConverter<Rational, String> $convertersgst = _r;
  static TypeConverter<Rational, String> $converterigst = _r;
  static TypeConverter<Rational, String> $converterroundOff = _r;
  static TypeConverter<Rational, String> $convertertotal = _r;
  static TypeConverter<Rational, String> $convertercostOfGoods = _r;
  static TypeConverter<Rational, String> $convertercommission = _r;
}

class SaleRow extends DataClass implements Insertable<SaleRow> {
  final int id;
  final String invoiceNo;
  final DateTime date;
  final int? customerId;

  /// Snapshots printed on the invoice.
  final String customerName;
  final String? customerGstin;
  final String placeOfSupply;
  final bool interState;
  final SaleChannel channel;
  final Rational taxable;
  final Rational cgst;
  final Rational sgst;
  final Rational igst;
  final Rational roundOff;
  final Rational total;
  final Rational costOfGoods;
  final String notes;
  final bool cancelled;
  final DateTime createdAt;

  /// Owner-defined channel (schema v8). `channel` above is legacy.
  final String channelName;
  final Rational commission;
  const SaleRow({
    required this.id,
    required this.invoiceNo,
    required this.date,
    this.customerId,
    required this.customerName,
    this.customerGstin,
    required this.placeOfSupply,
    required this.interState,
    required this.channel,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.roundOff,
    required this.total,
    required this.costOfGoods,
    required this.notes,
    required this.cancelled,
    required this.createdAt,
    required this.channelName,
    required this.commission,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['invoice_no'] = Variable<String>(invoiceNo);
    map['date'] = Variable<DateTime>(date);
    if (!nullToAbsent || customerId != null) {
      map['customer_id'] = Variable<int>(customerId);
    }
    map['customer_name'] = Variable<String>(customerName);
    if (!nullToAbsent || customerGstin != null) {
      map['customer_gstin'] = Variable<String>(customerGstin);
    }
    map['place_of_supply'] = Variable<String>(placeOfSupply);
    map['inter_state'] = Variable<bool>(interState);
    {
      map['channel'] = Variable<String>($SalesTable.$converterchannel.toSql(channel));
    }
    {
      map['taxable'] = Variable<String>($SalesTable.$convertertaxable.toSql(taxable));
    }
    {
      map['cgst'] = Variable<String>($SalesTable.$convertercgst.toSql(cgst));
    }
    {
      map['sgst'] = Variable<String>($SalesTable.$convertersgst.toSql(sgst));
    }
    {
      map['igst'] = Variable<String>($SalesTable.$converterigst.toSql(igst));
    }
    {
      map['round_off'] = Variable<String>($SalesTable.$converterroundOff.toSql(roundOff));
    }
    {
      map['total'] = Variable<String>($SalesTable.$convertertotal.toSql(total));
    }
    {
      map['cost_of_goods'] = Variable<String>($SalesTable.$convertercostOfGoods.toSql(costOfGoods));
    }
    map['notes'] = Variable<String>(notes);
    map['cancelled'] = Variable<bool>(cancelled);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['channel_name'] = Variable<String>(channelName);
    {
      map['commission'] = Variable<String>($SalesTable.$convertercommission.toSql(commission));
    }
    return map;
  }

  SalesCompanion toCompanion(bool nullToAbsent) {
    return SalesCompanion(
      id: Value(id),
      invoiceNo: Value(invoiceNo),
      date: Value(date),
      customerId: customerId == null && nullToAbsent ? const Value.absent() : Value(customerId),
      customerName: Value(customerName),
      customerGstin: customerGstin == null && nullToAbsent ? const Value.absent() : Value(customerGstin),
      placeOfSupply: Value(placeOfSupply),
      interState: Value(interState),
      channel: Value(channel),
      taxable: Value(taxable),
      cgst: Value(cgst),
      sgst: Value(sgst),
      igst: Value(igst),
      roundOff: Value(roundOff),
      total: Value(total),
      costOfGoods: Value(costOfGoods),
      notes: Value(notes),
      cancelled: Value(cancelled),
      createdAt: Value(createdAt),
      channelName: Value(channelName),
      commission: Value(commission),
    );
  }

  factory SaleRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SaleRow(
      id: serializer.fromJson<int>(json['id']),
      invoiceNo: serializer.fromJson<String>(json['invoiceNo']),
      date: serializer.fromJson<DateTime>(json['date']),
      customerId: serializer.fromJson<int?>(json['customerId']),
      customerName: serializer.fromJson<String>(json['customerName']),
      customerGstin: serializer.fromJson<String?>(json['customerGstin']),
      placeOfSupply: serializer.fromJson<String>(json['placeOfSupply']),
      interState: serializer.fromJson<bool>(json['interState']),
      channel: $SalesTable.$converterchannel.fromJson(serializer.fromJson<String>(json['channel'])),
      taxable: serializer.fromJson<Rational>(json['taxable']),
      cgst: serializer.fromJson<Rational>(json['cgst']),
      sgst: serializer.fromJson<Rational>(json['sgst']),
      igst: serializer.fromJson<Rational>(json['igst']),
      roundOff: serializer.fromJson<Rational>(json['roundOff']),
      total: serializer.fromJson<Rational>(json['total']),
      costOfGoods: serializer.fromJson<Rational>(json['costOfGoods']),
      notes: serializer.fromJson<String>(json['notes']),
      cancelled: serializer.fromJson<bool>(json['cancelled']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      channelName: serializer.fromJson<String>(json['channelName']),
      commission: serializer.fromJson<Rational>(json['commission']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'invoiceNo': serializer.toJson<String>(invoiceNo),
      'date': serializer.toJson<DateTime>(date),
      'customerId': serializer.toJson<int?>(customerId),
      'customerName': serializer.toJson<String>(customerName),
      'customerGstin': serializer.toJson<String?>(customerGstin),
      'placeOfSupply': serializer.toJson<String>(placeOfSupply),
      'interState': serializer.toJson<bool>(interState),
      'channel': serializer.toJson<String>($SalesTable.$converterchannel.toJson(channel)),
      'taxable': serializer.toJson<Rational>(taxable),
      'cgst': serializer.toJson<Rational>(cgst),
      'sgst': serializer.toJson<Rational>(sgst),
      'igst': serializer.toJson<Rational>(igst),
      'roundOff': serializer.toJson<Rational>(roundOff),
      'total': serializer.toJson<Rational>(total),
      'costOfGoods': serializer.toJson<Rational>(costOfGoods),
      'notes': serializer.toJson<String>(notes),
      'cancelled': serializer.toJson<bool>(cancelled),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'channelName': serializer.toJson<String>(channelName),
      'commission': serializer.toJson<Rational>(commission),
    };
  }

  SaleRow copyWith({
    int? id,
    String? invoiceNo,
    DateTime? date,
    Value<int?> customerId = const Value.absent(),
    String? customerName,
    Value<String?> customerGstin = const Value.absent(),
    String? placeOfSupply,
    bool? interState,
    SaleChannel? channel,
    Rational? taxable,
    Rational? cgst,
    Rational? sgst,
    Rational? igst,
    Rational? roundOff,
    Rational? total,
    Rational? costOfGoods,
    String? notes,
    bool? cancelled,
    DateTime? createdAt,
    String? channelName,
    Rational? commission,
  }) => SaleRow(
    id: id ?? this.id,
    invoiceNo: invoiceNo ?? this.invoiceNo,
    date: date ?? this.date,
    customerId: customerId.present ? customerId.value : this.customerId,
    customerName: customerName ?? this.customerName,
    customerGstin: customerGstin.present ? customerGstin.value : this.customerGstin,
    placeOfSupply: placeOfSupply ?? this.placeOfSupply,
    interState: interState ?? this.interState,
    channel: channel ?? this.channel,
    taxable: taxable ?? this.taxable,
    cgst: cgst ?? this.cgst,
    sgst: sgst ?? this.sgst,
    igst: igst ?? this.igst,
    roundOff: roundOff ?? this.roundOff,
    total: total ?? this.total,
    costOfGoods: costOfGoods ?? this.costOfGoods,
    notes: notes ?? this.notes,
    cancelled: cancelled ?? this.cancelled,
    createdAt: createdAt ?? this.createdAt,
    channelName: channelName ?? this.channelName,
    commission: commission ?? this.commission,
  );
  SaleRow copyWithCompanion(SalesCompanion data) {
    return SaleRow(
      id: data.id.present ? data.id.value : this.id,
      invoiceNo: data.invoiceNo.present ? data.invoiceNo.value : this.invoiceNo,
      date: data.date.present ? data.date.value : this.date,
      customerId: data.customerId.present ? data.customerId.value : this.customerId,
      customerName: data.customerName.present ? data.customerName.value : this.customerName,
      customerGstin: data.customerGstin.present ? data.customerGstin.value : this.customerGstin,
      placeOfSupply: data.placeOfSupply.present ? data.placeOfSupply.value : this.placeOfSupply,
      interState: data.interState.present ? data.interState.value : this.interState,
      channel: data.channel.present ? data.channel.value : this.channel,
      taxable: data.taxable.present ? data.taxable.value : this.taxable,
      cgst: data.cgst.present ? data.cgst.value : this.cgst,
      sgst: data.sgst.present ? data.sgst.value : this.sgst,
      igst: data.igst.present ? data.igst.value : this.igst,
      roundOff: data.roundOff.present ? data.roundOff.value : this.roundOff,
      total: data.total.present ? data.total.value : this.total,
      costOfGoods: data.costOfGoods.present ? data.costOfGoods.value : this.costOfGoods,
      notes: data.notes.present ? data.notes.value : this.notes,
      cancelled: data.cancelled.present ? data.cancelled.value : this.cancelled,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      channelName: data.channelName.present ? data.channelName.value : this.channelName,
      commission: data.commission.present ? data.commission.value : this.commission,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SaleRow(')
          ..write('id: $id, ')
          ..write('invoiceNo: $invoiceNo, ')
          ..write('date: $date, ')
          ..write('customerId: $customerId, ')
          ..write('customerName: $customerName, ')
          ..write('customerGstin: $customerGstin, ')
          ..write('placeOfSupply: $placeOfSupply, ')
          ..write('interState: $interState, ')
          ..write('channel: $channel, ')
          ..write('taxable: $taxable, ')
          ..write('cgst: $cgst, ')
          ..write('sgst: $sgst, ')
          ..write('igst: $igst, ')
          ..write('roundOff: $roundOff, ')
          ..write('total: $total, ')
          ..write('costOfGoods: $costOfGoods, ')
          ..write('notes: $notes, ')
          ..write('cancelled: $cancelled, ')
          ..write('createdAt: $createdAt, ')
          ..write('channelName: $channelName, ')
          ..write('commission: $commission')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    invoiceNo,
    date,
    customerId,
    customerName,
    customerGstin,
    placeOfSupply,
    interState,
    channel,
    taxable,
    cgst,
    sgst,
    igst,
    roundOff,
    total,
    costOfGoods,
    notes,
    cancelled,
    createdAt,
    channelName,
    commission,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SaleRow &&
          other.id == this.id &&
          other.invoiceNo == this.invoiceNo &&
          other.date == this.date &&
          other.customerId == this.customerId &&
          other.customerName == this.customerName &&
          other.customerGstin == this.customerGstin &&
          other.placeOfSupply == this.placeOfSupply &&
          other.interState == this.interState &&
          other.channel == this.channel &&
          other.taxable == this.taxable &&
          other.cgst == this.cgst &&
          other.sgst == this.sgst &&
          other.igst == this.igst &&
          other.roundOff == this.roundOff &&
          other.total == this.total &&
          other.costOfGoods == this.costOfGoods &&
          other.notes == this.notes &&
          other.cancelled == this.cancelled &&
          other.createdAt == this.createdAt &&
          other.channelName == this.channelName &&
          other.commission == this.commission);
}

class SalesCompanion extends UpdateCompanion<SaleRow> {
  final Value<int> id;
  final Value<String> invoiceNo;
  final Value<DateTime> date;
  final Value<int?> customerId;
  final Value<String> customerName;
  final Value<String?> customerGstin;
  final Value<String> placeOfSupply;
  final Value<bool> interState;
  final Value<SaleChannel> channel;
  final Value<Rational> taxable;
  final Value<Rational> cgst;
  final Value<Rational> sgst;
  final Value<Rational> igst;
  final Value<Rational> roundOff;
  final Value<Rational> total;
  final Value<Rational> costOfGoods;
  final Value<String> notes;
  final Value<bool> cancelled;
  final Value<DateTime> createdAt;
  final Value<String> channelName;
  final Value<Rational> commission;
  const SalesCompanion({
    this.id = const Value.absent(),
    this.invoiceNo = const Value.absent(),
    this.date = const Value.absent(),
    this.customerId = const Value.absent(),
    this.customerName = const Value.absent(),
    this.customerGstin = const Value.absent(),
    this.placeOfSupply = const Value.absent(),
    this.interState = const Value.absent(),
    this.channel = const Value.absent(),
    this.taxable = const Value.absent(),
    this.cgst = const Value.absent(),
    this.sgst = const Value.absent(),
    this.igst = const Value.absent(),
    this.roundOff = const Value.absent(),
    this.total = const Value.absent(),
    this.costOfGoods = const Value.absent(),
    this.notes = const Value.absent(),
    this.cancelled = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.channelName = const Value.absent(),
    this.commission = const Value.absent(),
  });
  SalesCompanion.insert({
    this.id = const Value.absent(),
    required String invoiceNo,
    required DateTime date,
    this.customerId = const Value.absent(),
    this.customerName = const Value.absent(),
    this.customerGstin = const Value.absent(),
    required String placeOfSupply,
    required bool interState,
    required SaleChannel channel,
    required Rational taxable,
    required Rational cgst,
    required Rational sgst,
    required Rational igst,
    required Rational roundOff,
    required Rational total,
    required Rational costOfGoods,
    this.notes = const Value.absent(),
    this.cancelled = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.channelName = const Value.absent(),
    this.commission = const Value.absent(),
  }) : invoiceNo = Value(invoiceNo),
       date = Value(date),
       placeOfSupply = Value(placeOfSupply),
       interState = Value(interState),
       channel = Value(channel),
       taxable = Value(taxable),
       cgst = Value(cgst),
       sgst = Value(sgst),
       igst = Value(igst),
       roundOff = Value(roundOff),
       total = Value(total),
       costOfGoods = Value(costOfGoods);
  static Insertable<SaleRow> custom({
    Expression<int>? id,
    Expression<String>? invoiceNo,
    Expression<DateTime>? date,
    Expression<int>? customerId,
    Expression<String>? customerName,
    Expression<String>? customerGstin,
    Expression<String>? placeOfSupply,
    Expression<bool>? interState,
    Expression<String>? channel,
    Expression<String>? taxable,
    Expression<String>? cgst,
    Expression<String>? sgst,
    Expression<String>? igst,
    Expression<String>? roundOff,
    Expression<String>? total,
    Expression<String>? costOfGoods,
    Expression<String>? notes,
    Expression<bool>? cancelled,
    Expression<DateTime>? createdAt,
    Expression<String>? channelName,
    Expression<String>? commission,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (invoiceNo != null) 'invoice_no': invoiceNo,
      if (date != null) 'date': date,
      if (customerId != null) 'customer_id': customerId,
      if (customerName != null) 'customer_name': customerName,
      if (customerGstin != null) 'customer_gstin': customerGstin,
      if (placeOfSupply != null) 'place_of_supply': placeOfSupply,
      if (interState != null) 'inter_state': interState,
      if (channel != null) 'channel': channel,
      if (taxable != null) 'taxable': taxable,
      if (cgst != null) 'cgst': cgst,
      if (sgst != null) 'sgst': sgst,
      if (igst != null) 'igst': igst,
      if (roundOff != null) 'round_off': roundOff,
      if (total != null) 'total': total,
      if (costOfGoods != null) 'cost_of_goods': costOfGoods,
      if (notes != null) 'notes': notes,
      if (cancelled != null) 'cancelled': cancelled,
      if (createdAt != null) 'created_at': createdAt,
      if (channelName != null) 'channel_name': channelName,
      if (commission != null) 'commission': commission,
    });
  }

  SalesCompanion copyWith({
    Value<int>? id,
    Value<String>? invoiceNo,
    Value<DateTime>? date,
    Value<int?>? customerId,
    Value<String>? customerName,
    Value<String?>? customerGstin,
    Value<String>? placeOfSupply,
    Value<bool>? interState,
    Value<SaleChannel>? channel,
    Value<Rational>? taxable,
    Value<Rational>? cgst,
    Value<Rational>? sgst,
    Value<Rational>? igst,
    Value<Rational>? roundOff,
    Value<Rational>? total,
    Value<Rational>? costOfGoods,
    Value<String>? notes,
    Value<bool>? cancelled,
    Value<DateTime>? createdAt,
    Value<String>? channelName,
    Value<Rational>? commission,
  }) {
    return SalesCompanion(
      id: id ?? this.id,
      invoiceNo: invoiceNo ?? this.invoiceNo,
      date: date ?? this.date,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerGstin: customerGstin ?? this.customerGstin,
      placeOfSupply: placeOfSupply ?? this.placeOfSupply,
      interState: interState ?? this.interState,
      channel: channel ?? this.channel,
      taxable: taxable ?? this.taxable,
      cgst: cgst ?? this.cgst,
      sgst: sgst ?? this.sgst,
      igst: igst ?? this.igst,
      roundOff: roundOff ?? this.roundOff,
      total: total ?? this.total,
      costOfGoods: costOfGoods ?? this.costOfGoods,
      notes: notes ?? this.notes,
      cancelled: cancelled ?? this.cancelled,
      createdAt: createdAt ?? this.createdAt,
      channelName: channelName ?? this.channelName,
      commission: commission ?? this.commission,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (invoiceNo.present) {
      map['invoice_no'] = Variable<String>(invoiceNo.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<int>(customerId.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (customerGstin.present) {
      map['customer_gstin'] = Variable<String>(customerGstin.value);
    }
    if (placeOfSupply.present) {
      map['place_of_supply'] = Variable<String>(placeOfSupply.value);
    }
    if (interState.present) {
      map['inter_state'] = Variable<bool>(interState.value);
    }
    if (channel.present) {
      map['channel'] = Variable<String>($SalesTable.$converterchannel.toSql(channel.value));
    }
    if (taxable.present) {
      map['taxable'] = Variable<String>($SalesTable.$convertertaxable.toSql(taxable.value));
    }
    if (cgst.present) {
      map['cgst'] = Variable<String>($SalesTable.$convertercgst.toSql(cgst.value));
    }
    if (sgst.present) {
      map['sgst'] = Variable<String>($SalesTable.$convertersgst.toSql(sgst.value));
    }
    if (igst.present) {
      map['igst'] = Variable<String>($SalesTable.$converterigst.toSql(igst.value));
    }
    if (roundOff.present) {
      map['round_off'] = Variable<String>($SalesTable.$converterroundOff.toSql(roundOff.value));
    }
    if (total.present) {
      map['total'] = Variable<String>($SalesTable.$convertertotal.toSql(total.value));
    }
    if (costOfGoods.present) {
      map['cost_of_goods'] = Variable<String>($SalesTable.$convertercostOfGoods.toSql(costOfGoods.value));
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (cancelled.present) {
      map['cancelled'] = Variable<bool>(cancelled.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (channelName.present) {
      map['channel_name'] = Variable<String>(channelName.value);
    }
    if (commission.present) {
      map['commission'] = Variable<String>($SalesTable.$convertercommission.toSql(commission.value));
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SalesCompanion(')
          ..write('id: $id, ')
          ..write('invoiceNo: $invoiceNo, ')
          ..write('date: $date, ')
          ..write('customerId: $customerId, ')
          ..write('customerName: $customerName, ')
          ..write('customerGstin: $customerGstin, ')
          ..write('placeOfSupply: $placeOfSupply, ')
          ..write('interState: $interState, ')
          ..write('channel: $channel, ')
          ..write('taxable: $taxable, ')
          ..write('cgst: $cgst, ')
          ..write('sgst: $sgst, ')
          ..write('igst: $igst, ')
          ..write('roundOff: $roundOff, ')
          ..write('total: $total, ')
          ..write('costOfGoods: $costOfGoods, ')
          ..write('notes: $notes, ')
          ..write('cancelled: $cancelled, ')
          ..write('createdAt: $createdAt, ')
          ..write('channelName: $channelName, ')
          ..write('commission: $commission')
          ..write(')'))
        .toString();
  }
}

class $SaleLinesTable extends SaleLines with TableInfo<$SaleLinesTable, SaleLineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SaleLinesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _saleIdMeta = const VerificationMeta('saleId');
  @override
  late final GeneratedColumn<int> saleId = GeneratedColumn<int>(
    'sale_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES sales (id)'),
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES items (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> qty = GeneratedColumn<String>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SaleLinesTable.$converterqty);
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> price = GeneratedColumn<String>(
    'price',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SaleLinesTable.$converterprice);
  static const VerificationMeta _priceIncludesTaxMeta = const VerificationMeta('priceIncludesTax');
  @override
  late final GeneratedColumn<bool> priceIncludesTax = GeneratedColumn<bool>(
    'price_includes_tax',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("price_includes_tax" IN (0, 1))'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> discount = GeneratedColumn<String>(
    'discount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0'),
  ).withConverter<Rational>($SaleLinesTable.$converterdiscount);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> gstRate = GeneratedColumn<String>(
    'gst_rate',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SaleLinesTable.$convertergstRate);
  static const VerificationMeta _hsnMeta = const VerificationMeta('hsn');
  @override
  late final GeneratedColumn<String> hsn = GeneratedColumn<String>(
    'hsn',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> taxable = GeneratedColumn<String>(
    'taxable',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SaleLinesTable.$convertertaxable);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> cgst = GeneratedColumn<String>(
    'cgst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SaleLinesTable.$convertercgst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> sgst = GeneratedColumn<String>(
    'sgst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SaleLinesTable.$convertersgst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> igst = GeneratedColumn<String>(
    'igst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SaleLinesTable.$converterigst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> stockQty = GeneratedColumn<String>(
    'stock_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SaleLinesTable.$converterstockQty);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> cost = GeneratedColumn<String>(
    'cost',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SaleLinesTable.$convertercost);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    saleId,
    itemId,
    qty,
    unit,
    price,
    priceIncludesTax,
    discount,
    gstRate,
    hsn,
    taxable,
    cgst,
    sgst,
    igst,
    stockQty,
    cost,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sale_lines';
  @override
  VerificationContext validateIntegrity(Insertable<SaleLineRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sale_id')) {
      context.handle(_saleIdMeta, saleId.isAcceptableOrUnknown(data['sale_id']!, _saleIdMeta));
    } else if (isInserting) {
      context.missing(_saleIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(_unitMeta, unit.isAcceptableOrUnknown(data['unit']!, _unitMeta));
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('price_includes_tax')) {
      context.handle(
        _priceIncludesTaxMeta,
        priceIncludesTax.isAcceptableOrUnknown(data['price_includes_tax']!, _priceIncludesTaxMeta),
      );
    } else if (isInserting) {
      context.missing(_priceIncludesTaxMeta);
    }
    if (data.containsKey('hsn')) {
      context.handle(_hsnMeta, hsn.isAcceptableOrUnknown(data['hsn']!, _hsnMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SaleLineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SaleLineRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      saleId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sale_id'])!,
      itemId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}item_id'])!,
      qty: $SaleLinesTable.$converterqty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}qty'])!,
      ),
      unit: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}unit'])!,
      price: $SaleLinesTable.$converterprice.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}price'])!,
      ),
      priceIncludesTax: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}price_includes_tax'],
      )!,
      discount: $SaleLinesTable.$converterdiscount.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}discount'])!,
      ),
      gstRate: $SaleLinesTable.$convertergstRate.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gst_rate'])!,
      ),
      hsn: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}hsn'])!,
      taxable: $SaleLinesTable.$convertertaxable.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}taxable'])!,
      ),
      cgst: $SaleLinesTable.$convertercgst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}cgst'])!,
      ),
      sgst: $SaleLinesTable.$convertersgst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sgst'])!,
      ),
      igst: $SaleLinesTable.$converterigst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}igst'])!,
      ),
      stockQty: $SaleLinesTable.$converterstockQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}stock_qty'])!,
      ),
      cost: $SaleLinesTable.$convertercost.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}cost'])!,
      ),
    );
  }

  @override
  $SaleLinesTable createAlias(String alias) {
    return $SaleLinesTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converterqty = _r;
  static TypeConverter<Rational, String> $converterprice = _r;
  static TypeConverter<Rational, String> $converterdiscount = _r;
  static TypeConverter<Rational, String> $convertergstRate = _r;
  static TypeConverter<Rational, String> $convertertaxable = _r;
  static TypeConverter<Rational, String> $convertercgst = _r;
  static TypeConverter<Rational, String> $convertersgst = _r;
  static TypeConverter<Rational, String> $converterigst = _r;
  static TypeConverter<Rational, String> $converterstockQty = _r;
  static TypeConverter<Rational, String> $convertercost = _r;
}

class SaleLineRow extends DataClass implements Insertable<SaleLineRow> {
  final int id;
  final int saleId;
  final int itemId;
  final Rational qty;
  final String unit;
  final Rational price;
  final bool priceIncludesTax;
  final Rational discount;
  final Rational gstRate;
  final String hsn;
  final Rational taxable;
  final Rational cgst;
  final Rational sgst;
  final Rational igst;
  final Rational stockQty;
  final Rational cost;
  const SaleLineRow({
    required this.id,
    required this.saleId,
    required this.itemId,
    required this.qty,
    required this.unit,
    required this.price,
    required this.priceIncludesTax,
    required this.discount,
    required this.gstRate,
    required this.hsn,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.stockQty,
    required this.cost,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sale_id'] = Variable<int>(saleId);
    map['item_id'] = Variable<int>(itemId);
    {
      map['qty'] = Variable<String>($SaleLinesTable.$converterqty.toSql(qty));
    }
    map['unit'] = Variable<String>(unit);
    {
      map['price'] = Variable<String>($SaleLinesTable.$converterprice.toSql(price));
    }
    map['price_includes_tax'] = Variable<bool>(priceIncludesTax);
    {
      map['discount'] = Variable<String>($SaleLinesTable.$converterdiscount.toSql(discount));
    }
    {
      map['gst_rate'] = Variable<String>($SaleLinesTable.$convertergstRate.toSql(gstRate));
    }
    map['hsn'] = Variable<String>(hsn);
    {
      map['taxable'] = Variable<String>($SaleLinesTable.$convertertaxable.toSql(taxable));
    }
    {
      map['cgst'] = Variable<String>($SaleLinesTable.$convertercgst.toSql(cgst));
    }
    {
      map['sgst'] = Variable<String>($SaleLinesTable.$convertersgst.toSql(sgst));
    }
    {
      map['igst'] = Variable<String>($SaleLinesTable.$converterigst.toSql(igst));
    }
    {
      map['stock_qty'] = Variable<String>($SaleLinesTable.$converterstockQty.toSql(stockQty));
    }
    {
      map['cost'] = Variable<String>($SaleLinesTable.$convertercost.toSql(cost));
    }
    return map;
  }

  SaleLinesCompanion toCompanion(bool nullToAbsent) {
    return SaleLinesCompanion(
      id: Value(id),
      saleId: Value(saleId),
      itemId: Value(itemId),
      qty: Value(qty),
      unit: Value(unit),
      price: Value(price),
      priceIncludesTax: Value(priceIncludesTax),
      discount: Value(discount),
      gstRate: Value(gstRate),
      hsn: Value(hsn),
      taxable: Value(taxable),
      cgst: Value(cgst),
      sgst: Value(sgst),
      igst: Value(igst),
      stockQty: Value(stockQty),
      cost: Value(cost),
    );
  }

  factory SaleLineRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SaleLineRow(
      id: serializer.fromJson<int>(json['id']),
      saleId: serializer.fromJson<int>(json['saleId']),
      itemId: serializer.fromJson<int>(json['itemId']),
      qty: serializer.fromJson<Rational>(json['qty']),
      unit: serializer.fromJson<String>(json['unit']),
      price: serializer.fromJson<Rational>(json['price']),
      priceIncludesTax: serializer.fromJson<bool>(json['priceIncludesTax']),
      discount: serializer.fromJson<Rational>(json['discount']),
      gstRate: serializer.fromJson<Rational>(json['gstRate']),
      hsn: serializer.fromJson<String>(json['hsn']),
      taxable: serializer.fromJson<Rational>(json['taxable']),
      cgst: serializer.fromJson<Rational>(json['cgst']),
      sgst: serializer.fromJson<Rational>(json['sgst']),
      igst: serializer.fromJson<Rational>(json['igst']),
      stockQty: serializer.fromJson<Rational>(json['stockQty']),
      cost: serializer.fromJson<Rational>(json['cost']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'saleId': serializer.toJson<int>(saleId),
      'itemId': serializer.toJson<int>(itemId),
      'qty': serializer.toJson<Rational>(qty),
      'unit': serializer.toJson<String>(unit),
      'price': serializer.toJson<Rational>(price),
      'priceIncludesTax': serializer.toJson<bool>(priceIncludesTax),
      'discount': serializer.toJson<Rational>(discount),
      'gstRate': serializer.toJson<Rational>(gstRate),
      'hsn': serializer.toJson<String>(hsn),
      'taxable': serializer.toJson<Rational>(taxable),
      'cgst': serializer.toJson<Rational>(cgst),
      'sgst': serializer.toJson<Rational>(sgst),
      'igst': serializer.toJson<Rational>(igst),
      'stockQty': serializer.toJson<Rational>(stockQty),
      'cost': serializer.toJson<Rational>(cost),
    };
  }

  SaleLineRow copyWith({
    int? id,
    int? saleId,
    int? itemId,
    Rational? qty,
    String? unit,
    Rational? price,
    bool? priceIncludesTax,
    Rational? discount,
    Rational? gstRate,
    String? hsn,
    Rational? taxable,
    Rational? cgst,
    Rational? sgst,
    Rational? igst,
    Rational? stockQty,
    Rational? cost,
  }) => SaleLineRow(
    id: id ?? this.id,
    saleId: saleId ?? this.saleId,
    itemId: itemId ?? this.itemId,
    qty: qty ?? this.qty,
    unit: unit ?? this.unit,
    price: price ?? this.price,
    priceIncludesTax: priceIncludesTax ?? this.priceIncludesTax,
    discount: discount ?? this.discount,
    gstRate: gstRate ?? this.gstRate,
    hsn: hsn ?? this.hsn,
    taxable: taxable ?? this.taxable,
    cgst: cgst ?? this.cgst,
    sgst: sgst ?? this.sgst,
    igst: igst ?? this.igst,
    stockQty: stockQty ?? this.stockQty,
    cost: cost ?? this.cost,
  );
  SaleLineRow copyWithCompanion(SaleLinesCompanion data) {
    return SaleLineRow(
      id: data.id.present ? data.id.value : this.id,
      saleId: data.saleId.present ? data.saleId.value : this.saleId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      qty: data.qty.present ? data.qty.value : this.qty,
      unit: data.unit.present ? data.unit.value : this.unit,
      price: data.price.present ? data.price.value : this.price,
      priceIncludesTax: data.priceIncludesTax.present ? data.priceIncludesTax.value : this.priceIncludesTax,
      discount: data.discount.present ? data.discount.value : this.discount,
      gstRate: data.gstRate.present ? data.gstRate.value : this.gstRate,
      hsn: data.hsn.present ? data.hsn.value : this.hsn,
      taxable: data.taxable.present ? data.taxable.value : this.taxable,
      cgst: data.cgst.present ? data.cgst.value : this.cgst,
      sgst: data.sgst.present ? data.sgst.value : this.sgst,
      igst: data.igst.present ? data.igst.value : this.igst,
      stockQty: data.stockQty.present ? data.stockQty.value : this.stockQty,
      cost: data.cost.present ? data.cost.value : this.cost,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SaleLineRow(')
          ..write('id: $id, ')
          ..write('saleId: $saleId, ')
          ..write('itemId: $itemId, ')
          ..write('qty: $qty, ')
          ..write('unit: $unit, ')
          ..write('price: $price, ')
          ..write('priceIncludesTax: $priceIncludesTax, ')
          ..write('discount: $discount, ')
          ..write('gstRate: $gstRate, ')
          ..write('hsn: $hsn, ')
          ..write('taxable: $taxable, ')
          ..write('cgst: $cgst, ')
          ..write('sgst: $sgst, ')
          ..write('igst: $igst, ')
          ..write('stockQty: $stockQty, ')
          ..write('cost: $cost')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    saleId,
    itemId,
    qty,
    unit,
    price,
    priceIncludesTax,
    discount,
    gstRate,
    hsn,
    taxable,
    cgst,
    sgst,
    igst,
    stockQty,
    cost,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SaleLineRow &&
          other.id == this.id &&
          other.saleId == this.saleId &&
          other.itemId == this.itemId &&
          other.qty == this.qty &&
          other.unit == this.unit &&
          other.price == this.price &&
          other.priceIncludesTax == this.priceIncludesTax &&
          other.discount == this.discount &&
          other.gstRate == this.gstRate &&
          other.hsn == this.hsn &&
          other.taxable == this.taxable &&
          other.cgst == this.cgst &&
          other.sgst == this.sgst &&
          other.igst == this.igst &&
          other.stockQty == this.stockQty &&
          other.cost == this.cost);
}

class SaleLinesCompanion extends UpdateCompanion<SaleLineRow> {
  final Value<int> id;
  final Value<int> saleId;
  final Value<int> itemId;
  final Value<Rational> qty;
  final Value<String> unit;
  final Value<Rational> price;
  final Value<bool> priceIncludesTax;
  final Value<Rational> discount;
  final Value<Rational> gstRate;
  final Value<String> hsn;
  final Value<Rational> taxable;
  final Value<Rational> cgst;
  final Value<Rational> sgst;
  final Value<Rational> igst;
  final Value<Rational> stockQty;
  final Value<Rational> cost;
  const SaleLinesCompanion({
    this.id = const Value.absent(),
    this.saleId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.qty = const Value.absent(),
    this.unit = const Value.absent(),
    this.price = const Value.absent(),
    this.priceIncludesTax = const Value.absent(),
    this.discount = const Value.absent(),
    this.gstRate = const Value.absent(),
    this.hsn = const Value.absent(),
    this.taxable = const Value.absent(),
    this.cgst = const Value.absent(),
    this.sgst = const Value.absent(),
    this.igst = const Value.absent(),
    this.stockQty = const Value.absent(),
    this.cost = const Value.absent(),
  });
  SaleLinesCompanion.insert({
    this.id = const Value.absent(),
    required int saleId,
    required int itemId,
    required Rational qty,
    required String unit,
    required Rational price,
    required bool priceIncludesTax,
    this.discount = const Value.absent(),
    required Rational gstRate,
    this.hsn = const Value.absent(),
    required Rational taxable,
    required Rational cgst,
    required Rational sgst,
    required Rational igst,
    required Rational stockQty,
    required Rational cost,
  }) : saleId = Value(saleId),
       itemId = Value(itemId),
       qty = Value(qty),
       unit = Value(unit),
       price = Value(price),
       priceIncludesTax = Value(priceIncludesTax),
       gstRate = Value(gstRate),
       taxable = Value(taxable),
       cgst = Value(cgst),
       sgst = Value(sgst),
       igst = Value(igst),
       stockQty = Value(stockQty),
       cost = Value(cost);
  static Insertable<SaleLineRow> custom({
    Expression<int>? id,
    Expression<int>? saleId,
    Expression<int>? itemId,
    Expression<String>? qty,
    Expression<String>? unit,
    Expression<String>? price,
    Expression<bool>? priceIncludesTax,
    Expression<String>? discount,
    Expression<String>? gstRate,
    Expression<String>? hsn,
    Expression<String>? taxable,
    Expression<String>? cgst,
    Expression<String>? sgst,
    Expression<String>? igst,
    Expression<String>? stockQty,
    Expression<String>? cost,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (saleId != null) 'sale_id': saleId,
      if (itemId != null) 'item_id': itemId,
      if (qty != null) 'qty': qty,
      if (unit != null) 'unit': unit,
      if (price != null) 'price': price,
      if (priceIncludesTax != null) 'price_includes_tax': priceIncludesTax,
      if (discount != null) 'discount': discount,
      if (gstRate != null) 'gst_rate': gstRate,
      if (hsn != null) 'hsn': hsn,
      if (taxable != null) 'taxable': taxable,
      if (cgst != null) 'cgst': cgst,
      if (sgst != null) 'sgst': sgst,
      if (igst != null) 'igst': igst,
      if (stockQty != null) 'stock_qty': stockQty,
      if (cost != null) 'cost': cost,
    });
  }

  SaleLinesCompanion copyWith({
    Value<int>? id,
    Value<int>? saleId,
    Value<int>? itemId,
    Value<Rational>? qty,
    Value<String>? unit,
    Value<Rational>? price,
    Value<bool>? priceIncludesTax,
    Value<Rational>? discount,
    Value<Rational>? gstRate,
    Value<String>? hsn,
    Value<Rational>? taxable,
    Value<Rational>? cgst,
    Value<Rational>? sgst,
    Value<Rational>? igst,
    Value<Rational>? stockQty,
    Value<Rational>? cost,
  }) {
    return SaleLinesCompanion(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      itemId: itemId ?? this.itemId,
      qty: qty ?? this.qty,
      unit: unit ?? this.unit,
      price: price ?? this.price,
      priceIncludesTax: priceIncludesTax ?? this.priceIncludesTax,
      discount: discount ?? this.discount,
      gstRate: gstRate ?? this.gstRate,
      hsn: hsn ?? this.hsn,
      taxable: taxable ?? this.taxable,
      cgst: cgst ?? this.cgst,
      sgst: sgst ?? this.sgst,
      igst: igst ?? this.igst,
      stockQty: stockQty ?? this.stockQty,
      cost: cost ?? this.cost,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (saleId.present) {
      map['sale_id'] = Variable<int>(saleId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (qty.present) {
      map['qty'] = Variable<String>($SaleLinesTable.$converterqty.toSql(qty.value));
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (price.present) {
      map['price'] = Variable<String>($SaleLinesTable.$converterprice.toSql(price.value));
    }
    if (priceIncludesTax.present) {
      map['price_includes_tax'] = Variable<bool>(priceIncludesTax.value);
    }
    if (discount.present) {
      map['discount'] = Variable<String>($SaleLinesTable.$converterdiscount.toSql(discount.value));
    }
    if (gstRate.present) {
      map['gst_rate'] = Variable<String>($SaleLinesTable.$convertergstRate.toSql(gstRate.value));
    }
    if (hsn.present) {
      map['hsn'] = Variable<String>(hsn.value);
    }
    if (taxable.present) {
      map['taxable'] = Variable<String>($SaleLinesTable.$convertertaxable.toSql(taxable.value));
    }
    if (cgst.present) {
      map['cgst'] = Variable<String>($SaleLinesTable.$convertercgst.toSql(cgst.value));
    }
    if (sgst.present) {
      map['sgst'] = Variable<String>($SaleLinesTable.$convertersgst.toSql(sgst.value));
    }
    if (igst.present) {
      map['igst'] = Variable<String>($SaleLinesTable.$converterigst.toSql(igst.value));
    }
    if (stockQty.present) {
      map['stock_qty'] = Variable<String>($SaleLinesTable.$converterstockQty.toSql(stockQty.value));
    }
    if (cost.present) {
      map['cost'] = Variable<String>($SaleLinesTable.$convertercost.toSql(cost.value));
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SaleLinesCompanion(')
          ..write('id: $id, ')
          ..write('saleId: $saleId, ')
          ..write('itemId: $itemId, ')
          ..write('qty: $qty, ')
          ..write('unit: $unit, ')
          ..write('price: $price, ')
          ..write('priceIncludesTax: $priceIncludesTax, ')
          ..write('discount: $discount, ')
          ..write('gstRate: $gstRate, ')
          ..write('hsn: $hsn, ')
          ..write('taxable: $taxable, ')
          ..write('cgst: $cgst, ')
          ..write('sgst: $sgst, ')
          ..write('igst: $igst, ')
          ..write('stockQty: $stockQty, ')
          ..write('cost: $cost')
          ..write(')'))
        .toString();
  }
}

class $PaymentsTable extends Payments with TableInfo<$PaymentsTable, PaymentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaymentsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta('customerId');
  @override
  late final GeneratedColumn<int> customerId = GeneratedColumn<int>(
    'customer_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES customers (id)'),
  );
  static const VerificationMeta _saleIdMeta = const VerificationMeta('saleId');
  @override
  late final GeneratedColumn<int> saleId = GeneratedColumn<int>(
    'sale_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES sales (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> amount = GeneratedColumn<String>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($PaymentsTable.$converteramount);
  @override
  late final GeneratedColumnWithTypeConverter<PayMode, String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<PayMode>($PaymentsTable.$convertermode);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _cancelledMeta = const VerificationMeta('cancelled');
  @override
  late final GeneratedColumn<bool> cancelled = GeneratedColumn<bool>(
    'cancelled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("cancelled" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, date, customerId, saleId, amount, mode, note, cancelled];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payments';
  @override
  VerificationContext validateIntegrity(Insertable<PaymentRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date')) {
      context.handle(_dateMeta, date.isAcceptableOrUnknown(data['date']!, _dateMeta));
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(_customerIdMeta, customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta));
    }
    if (data.containsKey('sale_id')) {
      context.handle(_saleIdMeta, saleId.isAcceptableOrUnknown(data['sale_id']!, _saleIdMeta));
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('cancelled')) {
      context.handle(_cancelledMeta, cancelled.isAcceptableOrUnknown(data['cancelled']!, _cancelledMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PaymentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaymentRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      date: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}date'])!,
      customerId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}customer_id']),
      saleId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sale_id']),
      amount: $PaymentsTable.$converteramount.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}amount'])!,
      ),
      mode: $PaymentsTable.$convertermode.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mode'])!,
      ),
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note'])!,
      cancelled: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}cancelled'])!,
    );
  }

  @override
  $PaymentsTable createAlias(String alias) {
    return $PaymentsTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converteramount = _r;
  static JsonTypeConverter2<PayMode, String, String> $convertermode = const EnumNameConverter<PayMode>(PayMode.values);
}

class PaymentRow extends DataClass implements Insertable<PaymentRow> {
  final int id;
  final DateTime date;
  final int? customerId;
  final int? saleId;
  final Rational amount;
  final PayMode mode;
  final String note;
  final bool cancelled;
  const PaymentRow({
    required this.id,
    required this.date,
    this.customerId,
    this.saleId,
    required this.amount,
    required this.mode,
    required this.note,
    required this.cancelled,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['date'] = Variable<DateTime>(date);
    if (!nullToAbsent || customerId != null) {
      map['customer_id'] = Variable<int>(customerId);
    }
    if (!nullToAbsent || saleId != null) {
      map['sale_id'] = Variable<int>(saleId);
    }
    {
      map['amount'] = Variable<String>($PaymentsTable.$converteramount.toSql(amount));
    }
    {
      map['mode'] = Variable<String>($PaymentsTable.$convertermode.toSql(mode));
    }
    map['note'] = Variable<String>(note);
    map['cancelled'] = Variable<bool>(cancelled);
    return map;
  }

  PaymentsCompanion toCompanion(bool nullToAbsent) {
    return PaymentsCompanion(
      id: Value(id),
      date: Value(date),
      customerId: customerId == null && nullToAbsent ? const Value.absent() : Value(customerId),
      saleId: saleId == null && nullToAbsent ? const Value.absent() : Value(saleId),
      amount: Value(amount),
      mode: Value(mode),
      note: Value(note),
      cancelled: Value(cancelled),
    );
  }

  factory PaymentRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaymentRow(
      id: serializer.fromJson<int>(json['id']),
      date: serializer.fromJson<DateTime>(json['date']),
      customerId: serializer.fromJson<int?>(json['customerId']),
      saleId: serializer.fromJson<int?>(json['saleId']),
      amount: serializer.fromJson<Rational>(json['amount']),
      mode: $PaymentsTable.$convertermode.fromJson(serializer.fromJson<String>(json['mode'])),
      note: serializer.fromJson<String>(json['note']),
      cancelled: serializer.fromJson<bool>(json['cancelled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'date': serializer.toJson<DateTime>(date),
      'customerId': serializer.toJson<int?>(customerId),
      'saleId': serializer.toJson<int?>(saleId),
      'amount': serializer.toJson<Rational>(amount),
      'mode': serializer.toJson<String>($PaymentsTable.$convertermode.toJson(mode)),
      'note': serializer.toJson<String>(note),
      'cancelled': serializer.toJson<bool>(cancelled),
    };
  }

  PaymentRow copyWith({
    int? id,
    DateTime? date,
    Value<int?> customerId = const Value.absent(),
    Value<int?> saleId = const Value.absent(),
    Rational? amount,
    PayMode? mode,
    String? note,
    bool? cancelled,
  }) => PaymentRow(
    id: id ?? this.id,
    date: date ?? this.date,
    customerId: customerId.present ? customerId.value : this.customerId,
    saleId: saleId.present ? saleId.value : this.saleId,
    amount: amount ?? this.amount,
    mode: mode ?? this.mode,
    note: note ?? this.note,
    cancelled: cancelled ?? this.cancelled,
  );
  PaymentRow copyWithCompanion(PaymentsCompanion data) {
    return PaymentRow(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      customerId: data.customerId.present ? data.customerId.value : this.customerId,
      saleId: data.saleId.present ? data.saleId.value : this.saleId,
      amount: data.amount.present ? data.amount.value : this.amount,
      mode: data.mode.present ? data.mode.value : this.mode,
      note: data.note.present ? data.note.value : this.note,
      cancelled: data.cancelled.present ? data.cancelled.value : this.cancelled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaymentRow(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('customerId: $customerId, ')
          ..write('saleId: $saleId, ')
          ..write('amount: $amount, ')
          ..write('mode: $mode, ')
          ..write('note: $note, ')
          ..write('cancelled: $cancelled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, date, customerId, saleId, amount, mode, note, cancelled);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaymentRow &&
          other.id == this.id &&
          other.date == this.date &&
          other.customerId == this.customerId &&
          other.saleId == this.saleId &&
          other.amount == this.amount &&
          other.mode == this.mode &&
          other.note == this.note &&
          other.cancelled == this.cancelled);
}

class PaymentsCompanion extends UpdateCompanion<PaymentRow> {
  final Value<int> id;
  final Value<DateTime> date;
  final Value<int?> customerId;
  final Value<int?> saleId;
  final Value<Rational> amount;
  final Value<PayMode> mode;
  final Value<String> note;
  final Value<bool> cancelled;
  const PaymentsCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.customerId = const Value.absent(),
    this.saleId = const Value.absent(),
    this.amount = const Value.absent(),
    this.mode = const Value.absent(),
    this.note = const Value.absent(),
    this.cancelled = const Value.absent(),
  });
  PaymentsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime date,
    this.customerId = const Value.absent(),
    this.saleId = const Value.absent(),
    required Rational amount,
    required PayMode mode,
    this.note = const Value.absent(),
    this.cancelled = const Value.absent(),
  }) : date = Value(date),
       amount = Value(amount),
       mode = Value(mode);
  static Insertable<PaymentRow> custom({
    Expression<int>? id,
    Expression<DateTime>? date,
    Expression<int>? customerId,
    Expression<int>? saleId,
    Expression<String>? amount,
    Expression<String>? mode,
    Expression<String>? note,
    Expression<bool>? cancelled,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (customerId != null) 'customer_id': customerId,
      if (saleId != null) 'sale_id': saleId,
      if (amount != null) 'amount': amount,
      if (mode != null) 'mode': mode,
      if (note != null) 'note': note,
      if (cancelled != null) 'cancelled': cancelled,
    });
  }

  PaymentsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? date,
    Value<int?>? customerId,
    Value<int?>? saleId,
    Value<Rational>? amount,
    Value<PayMode>? mode,
    Value<String>? note,
    Value<bool>? cancelled,
  }) {
    return PaymentsCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      customerId: customerId ?? this.customerId,
      saleId: saleId ?? this.saleId,
      amount: amount ?? this.amount,
      mode: mode ?? this.mode,
      note: note ?? this.note,
      cancelled: cancelled ?? this.cancelled,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<int>(customerId.value);
    }
    if (saleId.present) {
      map['sale_id'] = Variable<int>(saleId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>($PaymentsTable.$converteramount.toSql(amount.value));
    }
    if (mode.present) {
      map['mode'] = Variable<String>($PaymentsTable.$convertermode.toSql(mode.value));
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (cancelled.present) {
      map['cancelled'] = Variable<bool>(cancelled.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaymentsCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('customerId: $customerId, ')
          ..write('saleId: $saleId, ')
          ..write('amount: $amount, ')
          ..write('mode: $mode, ')
          ..write('note: $note, ')
          ..write('cancelled: $cancelled')
          ..write(')'))
        .toString();
  }
}

class $ExpensesTable extends Expenses with TableInfo<$ExpensesTable, ExpenseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExpensesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ExpenseKind, String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ExpenseKind>($ExpensesTable.$converterkind);
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> amount = GeneratedColumn<String>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($ExpensesTable.$converteramount);
  @override
  late final GeneratedColumnWithTypeConverter<PayMode, String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<PayMode>($ExpensesTable.$convertermode);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _removedMeta = const VerificationMeta('removed');
  @override
  late final GeneratedColumn<bool> removed = GeneratedColumn<bool>(
    'removed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("removed" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, date, kind, category, amount, mode, note, removed];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expenses';
  @override
  VerificationContext validateIntegrity(Insertable<ExpenseRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date')) {
      context.handle(_dateMeta, date.isAcceptableOrUnknown(data['date']!, _dateMeta));
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta, category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('removed')) {
      context.handle(_removedMeta, removed.isAcceptableOrUnknown(data['removed']!, _removedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExpenseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExpenseRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      date: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}date'])!,
      kind: $ExpensesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ),
      category: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}category'])!,
      amount: $ExpensesTable.$converteramount.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}amount'])!,
      ),
      mode: $ExpensesTable.$convertermode.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mode'])!,
      ),
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note'])!,
      removed: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}removed'])!,
    );
  }

  @override
  $ExpensesTable createAlias(String alias) {
    return $ExpensesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ExpenseKind, String, String> $converterkind = const EnumNameConverter<ExpenseKind>(
    ExpenseKind.values,
  );
  static TypeConverter<Rational, String> $converteramount = _r;
  static JsonTypeConverter2<PayMode, String, String> $convertermode = const EnumNameConverter<PayMode>(PayMode.values);
}

class ExpenseRow extends DataClass implements Insertable<ExpenseRow> {
  final int id;
  final DateTime date;
  final ExpenseKind kind;
  final String category;
  final Rational amount;
  final PayMode mode;
  final String note;
  final bool removed;
  const ExpenseRow({
    required this.id,
    required this.date,
    required this.kind,
    required this.category,
    required this.amount,
    required this.mode,
    required this.note,
    required this.removed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['date'] = Variable<DateTime>(date);
    {
      map['kind'] = Variable<String>($ExpensesTable.$converterkind.toSql(kind));
    }
    map['category'] = Variable<String>(category);
    {
      map['amount'] = Variable<String>($ExpensesTable.$converteramount.toSql(amount));
    }
    {
      map['mode'] = Variable<String>($ExpensesTable.$convertermode.toSql(mode));
    }
    map['note'] = Variable<String>(note);
    map['removed'] = Variable<bool>(removed);
    return map;
  }

  ExpensesCompanion toCompanion(bool nullToAbsent) {
    return ExpensesCompanion(
      id: Value(id),
      date: Value(date),
      kind: Value(kind),
      category: Value(category),
      amount: Value(amount),
      mode: Value(mode),
      note: Value(note),
      removed: Value(removed),
    );
  }

  factory ExpenseRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExpenseRow(
      id: serializer.fromJson<int>(json['id']),
      date: serializer.fromJson<DateTime>(json['date']),
      kind: $ExpensesTable.$converterkind.fromJson(serializer.fromJson<String>(json['kind'])),
      category: serializer.fromJson<String>(json['category']),
      amount: serializer.fromJson<Rational>(json['amount']),
      mode: $ExpensesTable.$convertermode.fromJson(serializer.fromJson<String>(json['mode'])),
      note: serializer.fromJson<String>(json['note']),
      removed: serializer.fromJson<bool>(json['removed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'date': serializer.toJson<DateTime>(date),
      'kind': serializer.toJson<String>($ExpensesTable.$converterkind.toJson(kind)),
      'category': serializer.toJson<String>(category),
      'amount': serializer.toJson<Rational>(amount),
      'mode': serializer.toJson<String>($ExpensesTable.$convertermode.toJson(mode)),
      'note': serializer.toJson<String>(note),
      'removed': serializer.toJson<bool>(removed),
    };
  }

  ExpenseRow copyWith({
    int? id,
    DateTime? date,
    ExpenseKind? kind,
    String? category,
    Rational? amount,
    PayMode? mode,
    String? note,
    bool? removed,
  }) => ExpenseRow(
    id: id ?? this.id,
    date: date ?? this.date,
    kind: kind ?? this.kind,
    category: category ?? this.category,
    amount: amount ?? this.amount,
    mode: mode ?? this.mode,
    note: note ?? this.note,
    removed: removed ?? this.removed,
  );
  ExpenseRow copyWithCompanion(ExpensesCompanion data) {
    return ExpenseRow(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      kind: data.kind.present ? data.kind.value : this.kind,
      category: data.category.present ? data.category.value : this.category,
      amount: data.amount.present ? data.amount.value : this.amount,
      mode: data.mode.present ? data.mode.value : this.mode,
      note: data.note.present ? data.note.value : this.note,
      removed: data.removed.present ? data.removed.value : this.removed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExpenseRow(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('kind: $kind, ')
          ..write('category: $category, ')
          ..write('amount: $amount, ')
          ..write('mode: $mode, ')
          ..write('note: $note, ')
          ..write('removed: $removed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, date, kind, category, amount, mode, note, removed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExpenseRow &&
          other.id == this.id &&
          other.date == this.date &&
          other.kind == this.kind &&
          other.category == this.category &&
          other.amount == this.amount &&
          other.mode == this.mode &&
          other.note == this.note &&
          other.removed == this.removed);
}

class ExpensesCompanion extends UpdateCompanion<ExpenseRow> {
  final Value<int> id;
  final Value<DateTime> date;
  final Value<ExpenseKind> kind;
  final Value<String> category;
  final Value<Rational> amount;
  final Value<PayMode> mode;
  final Value<String> note;
  final Value<bool> removed;
  const ExpensesCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.kind = const Value.absent(),
    this.category = const Value.absent(),
    this.amount = const Value.absent(),
    this.mode = const Value.absent(),
    this.note = const Value.absent(),
    this.removed = const Value.absent(),
  });
  ExpensesCompanion.insert({
    this.id = const Value.absent(),
    required DateTime date,
    required ExpenseKind kind,
    required String category,
    required Rational amount,
    required PayMode mode,
    this.note = const Value.absent(),
    this.removed = const Value.absent(),
  }) : date = Value(date),
       kind = Value(kind),
       category = Value(category),
       amount = Value(amount),
       mode = Value(mode);
  static Insertable<ExpenseRow> custom({
    Expression<int>? id,
    Expression<DateTime>? date,
    Expression<String>? kind,
    Expression<String>? category,
    Expression<String>? amount,
    Expression<String>? mode,
    Expression<String>? note,
    Expression<bool>? removed,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (kind != null) 'kind': kind,
      if (category != null) 'category': category,
      if (amount != null) 'amount': amount,
      if (mode != null) 'mode': mode,
      if (note != null) 'note': note,
      if (removed != null) 'removed': removed,
    });
  }

  ExpensesCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? date,
    Value<ExpenseKind>? kind,
    Value<String>? category,
    Value<Rational>? amount,
    Value<PayMode>? mode,
    Value<String>? note,
    Value<bool>? removed,
  }) {
    return ExpensesCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      kind: kind ?? this.kind,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      mode: mode ?? this.mode,
      note: note ?? this.note,
      removed: removed ?? this.removed,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>($ExpensesTable.$converterkind.toSql(kind.value));
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>($ExpensesTable.$converteramount.toSql(amount.value));
    }
    if (mode.present) {
      map['mode'] = Variable<String>($ExpensesTable.$convertermode.toSql(mode.value));
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (removed.present) {
      map['removed'] = Variable<bool>(removed.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpensesCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('kind: $kind, ')
          ..write('category: $category, ')
          ..write('amount: $amount, ')
          ..write('mode: $mode, ')
          ..write('note: $note, ')
          ..write('removed: $removed')
          ..write(')'))
        .toString();
  }
}

class $SalesChannelsTable extends SalesChannels with TableInfo<$SalesChannelsTable, ChannelRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SalesChannelsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 60),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> commissionPct = GeneratedColumn<String>(
    'commission_pct',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0'),
  ).withConverter<Rational>($SalesChannelsTable.$convertercommissionPct);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> feePerBill = GeneratedColumn<String>(
    'fee_per_bill',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0'),
  ).withConverter<Rational>($SalesChannelsTable.$converterfeePerBill);
  static const VerificationMeta _pricesIncludeTaxMeta = const VerificationMeta('pricesIncludeTax');
  @override
  late final GeneratedColumn<bool> pricesIncludeTax = GeneratedColumn<bool>(
    'prices_include_tax',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("prices_include_tax" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, commissionPct, feePerBill, pricesIncludeTax, sortOrder, active];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sales_channels';
  @override
  VerificationContext validateIntegrity(Insertable<ChannelRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('prices_include_tax')) {
      context.handle(
        _pricesIncludeTaxMeta,
        pricesIncludeTax.isAcceptableOrUnknown(data['prices_include_tax']!, _pricesIncludeTaxMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta, sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChannelRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChannelRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      commissionPct: $SalesChannelsTable.$convertercommissionPct.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}commission_pct'])!,
      ),
      feePerBill: $SalesChannelsTable.$converterfeePerBill.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}fee_per_bill'])!,
      ),
      pricesIncludeTax: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}prices_include_tax'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      active: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}active'])!,
    );
  }

  @override
  $SalesChannelsTable createAlias(String alias) {
    return $SalesChannelsTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $convertercommissionPct = _r;
  static TypeConverter<Rational, String> $converterfeePerBill = _r;
}

class ChannelRow extends DataClass implements Insertable<ChannelRow> {
  final int id;
  final String name;

  /// Commission % on the value before GST (marketplaces, agents…).
  final Rational commissionPct;
  final Rational feePerBill;

  /// Prices on this channel normally include GST (counter / MRP style).
  final bool pricesIncludeTax;
  final int sortOrder;
  final bool active;
  const ChannelRow({
    required this.id,
    required this.name,
    required this.commissionPct,
    required this.feePerBill,
    required this.pricesIncludeTax,
    required this.sortOrder,
    required this.active,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    {
      map['commission_pct'] = Variable<String>($SalesChannelsTable.$convertercommissionPct.toSql(commissionPct));
    }
    {
      map['fee_per_bill'] = Variable<String>($SalesChannelsTable.$converterfeePerBill.toSql(feePerBill));
    }
    map['prices_include_tax'] = Variable<bool>(pricesIncludeTax);
    map['sort_order'] = Variable<int>(sortOrder);
    map['active'] = Variable<bool>(active);
    return map;
  }

  SalesChannelsCompanion toCompanion(bool nullToAbsent) {
    return SalesChannelsCompanion(
      id: Value(id),
      name: Value(name),
      commissionPct: Value(commissionPct),
      feePerBill: Value(feePerBill),
      pricesIncludeTax: Value(pricesIncludeTax),
      sortOrder: Value(sortOrder),
      active: Value(active),
    );
  }

  factory ChannelRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChannelRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      commissionPct: serializer.fromJson<Rational>(json['commissionPct']),
      feePerBill: serializer.fromJson<Rational>(json['feePerBill']),
      pricesIncludeTax: serializer.fromJson<bool>(json['pricesIncludeTax']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      active: serializer.fromJson<bool>(json['active']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'commissionPct': serializer.toJson<Rational>(commissionPct),
      'feePerBill': serializer.toJson<Rational>(feePerBill),
      'pricesIncludeTax': serializer.toJson<bool>(pricesIncludeTax),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'active': serializer.toJson<bool>(active),
    };
  }

  ChannelRow copyWith({
    int? id,
    String? name,
    Rational? commissionPct,
    Rational? feePerBill,
    bool? pricesIncludeTax,
    int? sortOrder,
    bool? active,
  }) => ChannelRow(
    id: id ?? this.id,
    name: name ?? this.name,
    commissionPct: commissionPct ?? this.commissionPct,
    feePerBill: feePerBill ?? this.feePerBill,
    pricesIncludeTax: pricesIncludeTax ?? this.pricesIncludeTax,
    sortOrder: sortOrder ?? this.sortOrder,
    active: active ?? this.active,
  );
  ChannelRow copyWithCompanion(SalesChannelsCompanion data) {
    return ChannelRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      commissionPct: data.commissionPct.present ? data.commissionPct.value : this.commissionPct,
      feePerBill: data.feePerBill.present ? data.feePerBill.value : this.feePerBill,
      pricesIncludeTax: data.pricesIncludeTax.present ? data.pricesIncludeTax.value : this.pricesIncludeTax,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      active: data.active.present ? data.active.value : this.active,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChannelRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('commissionPct: $commissionPct, ')
          ..write('feePerBill: $feePerBill, ')
          ..write('pricesIncludeTax: $pricesIncludeTax, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('active: $active')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, commissionPct, feePerBill, pricesIncludeTax, sortOrder, active);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChannelRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.commissionPct == this.commissionPct &&
          other.feePerBill == this.feePerBill &&
          other.pricesIncludeTax == this.pricesIncludeTax &&
          other.sortOrder == this.sortOrder &&
          other.active == this.active);
}

class SalesChannelsCompanion extends UpdateCompanion<ChannelRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<Rational> commissionPct;
  final Value<Rational> feePerBill;
  final Value<bool> pricesIncludeTax;
  final Value<int> sortOrder;
  final Value<bool> active;
  const SalesChannelsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.commissionPct = const Value.absent(),
    this.feePerBill = const Value.absent(),
    this.pricesIncludeTax = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.active = const Value.absent(),
  });
  SalesChannelsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.commissionPct = const Value.absent(),
    this.feePerBill = const Value.absent(),
    this.pricesIncludeTax = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.active = const Value.absent(),
  }) : name = Value(name);
  static Insertable<ChannelRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? commissionPct,
    Expression<String>? feePerBill,
    Expression<bool>? pricesIncludeTax,
    Expression<int>? sortOrder,
    Expression<bool>? active,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (commissionPct != null) 'commission_pct': commissionPct,
      if (feePerBill != null) 'fee_per_bill': feePerBill,
      if (pricesIncludeTax != null) 'prices_include_tax': pricesIncludeTax,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (active != null) 'active': active,
    });
  }

  SalesChannelsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<Rational>? commissionPct,
    Value<Rational>? feePerBill,
    Value<bool>? pricesIncludeTax,
    Value<int>? sortOrder,
    Value<bool>? active,
  }) {
    return SalesChannelsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      commissionPct: commissionPct ?? this.commissionPct,
      feePerBill: feePerBill ?? this.feePerBill,
      pricesIncludeTax: pricesIncludeTax ?? this.pricesIncludeTax,
      sortOrder: sortOrder ?? this.sortOrder,
      active: active ?? this.active,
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
    if (commissionPct.present) {
      map['commission_pct'] = Variable<String>($SalesChannelsTable.$convertercommissionPct.toSql(commissionPct.value));
    }
    if (feePerBill.present) {
      map['fee_per_bill'] = Variable<String>($SalesChannelsTable.$converterfeePerBill.toSql(feePerBill.value));
    }
    if (pricesIncludeTax.present) {
      map['prices_include_tax'] = Variable<bool>(pricesIncludeTax.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SalesChannelsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('commissionPct: $commissionPct, ')
          ..write('feePerBill: $feePerBill, ')
          ..write('pricesIncludeTax: $pricesIncludeTax, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('active: $active')
          ..write(')'))
        .toString();
  }
}

class $CreditNotesTable extends CreditNotes with TableInfo<$CreditNotesTable, CreditNoteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CreditNotesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _noteNoMeta = const VerificationMeta('noteNo');
  @override
  late final GeneratedColumn<String> noteNo = GeneratedColumn<String>(
    'note_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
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
  static const VerificationMeta _saleIdMeta = const VerificationMeta('saleId');
  @override
  late final GeneratedColumn<int> saleId = GeneratedColumn<int>(
    'sale_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES sales (id)'),
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta('customerId');
  @override
  late final GeneratedColumn<int> customerId = GeneratedColumn<int>(
    'customer_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES customers (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> taxable = GeneratedColumn<String>(
    'taxable',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNotesTable.$convertertaxable);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> cgst = GeneratedColumn<String>(
    'cgst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNotesTable.$convertercgst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> sgst = GeneratedColumn<String>(
    'sgst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNotesTable.$convertersgst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> igst = GeneratedColumn<String>(
    'igst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNotesTable.$converterigst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> roundOff = GeneratedColumn<String>(
    'round_off',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNotesTable.$converterroundOff);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> total = GeneratedColumn<String>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNotesTable.$convertertotal);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> restockedCost = GeneratedColumn<String>(
    'restocked_cost',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNotesTable.$converterrestockedCost);
  @override
  late final GeneratedColumnWithTypeConverter<PayMode?, String> refundMode = GeneratedColumn<String>(
    'refund_mode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<PayMode?>($CreditNotesTable.$converterrefundModen);
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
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
    noteNo,
    date,
    saleId,
    customerId,
    taxable,
    cgst,
    sgst,
    igst,
    roundOff,
    total,
    restockedCost,
    refundMode,
    reason,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'credit_notes';
  @override
  VerificationContext validateIntegrity(Insertable<CreditNoteRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('note_no')) {
      context.handle(_noteNoMeta, noteNo.isAcceptableOrUnknown(data['note_no']!, _noteNoMeta));
    } else if (isInserting) {
      context.missing(_noteNoMeta);
    }
    if (data.containsKey('date')) {
      context.handle(_dateMeta, date.isAcceptableOrUnknown(data['date']!, _dateMeta));
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('sale_id')) {
      context.handle(_saleIdMeta, saleId.isAcceptableOrUnknown(data['sale_id']!, _saleIdMeta));
    } else if (isInserting) {
      context.missing(_saleIdMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(_customerIdMeta, customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta));
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta, reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CreditNoteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CreditNoteRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      noteNo: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note_no'])!,
      date: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}date'])!,
      saleId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sale_id'])!,
      customerId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}customer_id']),
      taxable: $CreditNotesTable.$convertertaxable.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}taxable'])!,
      ),
      cgst: $CreditNotesTable.$convertercgst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}cgst'])!,
      ),
      sgst: $CreditNotesTable.$convertersgst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sgst'])!,
      ),
      igst: $CreditNotesTable.$converterigst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}igst'])!,
      ),
      roundOff: $CreditNotesTable.$converterroundOff.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}round_off'])!,
      ),
      total: $CreditNotesTable.$convertertotal.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}total'])!,
      ),
      restockedCost: $CreditNotesTable.$converterrestockedCost.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}restocked_cost'])!,
      ),
      refundMode: $CreditNotesTable.$converterrefundModen.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}refund_mode']),
      ),
      reason: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reason'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $CreditNotesTable createAlias(String alias) {
    return $CreditNotesTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $convertertaxable = _r;
  static TypeConverter<Rational, String> $convertercgst = _r;
  static TypeConverter<Rational, String> $convertersgst = _r;
  static TypeConverter<Rational, String> $converterigst = _r;
  static TypeConverter<Rational, String> $converterroundOff = _r;
  static TypeConverter<Rational, String> $convertertotal = _r;
  static TypeConverter<Rational, String> $converterrestockedCost = _r;
  static JsonTypeConverter2<PayMode, String, String> $converterrefundMode = const EnumNameConverter<PayMode>(
    PayMode.values,
  );
  static JsonTypeConverter2<PayMode?, String?, String?> $converterrefundModen = JsonTypeConverter2.asNullable(
    $converterrefundMode,
  );
}

class CreditNoteRow extends DataClass implements Insertable<CreditNoteRow> {
  final int id;
  final String noteNo;
  final DateTime date;
  final int saleId;
  final int? customerId;
  final Rational taxable;
  final Rational cgst;
  final Rational sgst;
  final Rational igst;
  final Rational roundOff;
  final Rational total;

  /// Cost of goods put back into stock (reduces cost of goods sold).
  final Rational restockedCost;

  /// How the money went back: null = reduced the customer's dues.
  final PayMode? refundMode;
  final String reason;
  final DateTime createdAt;
  const CreditNoteRow({
    required this.id,
    required this.noteNo,
    required this.date,
    required this.saleId,
    this.customerId,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.roundOff,
    required this.total,
    required this.restockedCost,
    this.refundMode,
    required this.reason,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['note_no'] = Variable<String>(noteNo);
    map['date'] = Variable<DateTime>(date);
    map['sale_id'] = Variable<int>(saleId);
    if (!nullToAbsent || customerId != null) {
      map['customer_id'] = Variable<int>(customerId);
    }
    {
      map['taxable'] = Variable<String>($CreditNotesTable.$convertertaxable.toSql(taxable));
    }
    {
      map['cgst'] = Variable<String>($CreditNotesTable.$convertercgst.toSql(cgst));
    }
    {
      map['sgst'] = Variable<String>($CreditNotesTable.$convertersgst.toSql(sgst));
    }
    {
      map['igst'] = Variable<String>($CreditNotesTable.$converterigst.toSql(igst));
    }
    {
      map['round_off'] = Variable<String>($CreditNotesTable.$converterroundOff.toSql(roundOff));
    }
    {
      map['total'] = Variable<String>($CreditNotesTable.$convertertotal.toSql(total));
    }
    {
      map['restocked_cost'] = Variable<String>($CreditNotesTable.$converterrestockedCost.toSql(restockedCost));
    }
    if (!nullToAbsent || refundMode != null) {
      map['refund_mode'] = Variable<String>($CreditNotesTable.$converterrefundModen.toSql(refundMode));
    }
    map['reason'] = Variable<String>(reason);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CreditNotesCompanion toCompanion(bool nullToAbsent) {
    return CreditNotesCompanion(
      id: Value(id),
      noteNo: Value(noteNo),
      date: Value(date),
      saleId: Value(saleId),
      customerId: customerId == null && nullToAbsent ? const Value.absent() : Value(customerId),
      taxable: Value(taxable),
      cgst: Value(cgst),
      sgst: Value(sgst),
      igst: Value(igst),
      roundOff: Value(roundOff),
      total: Value(total),
      restockedCost: Value(restockedCost),
      refundMode: refundMode == null && nullToAbsent ? const Value.absent() : Value(refundMode),
      reason: Value(reason),
      createdAt: Value(createdAt),
    );
  }

  factory CreditNoteRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CreditNoteRow(
      id: serializer.fromJson<int>(json['id']),
      noteNo: serializer.fromJson<String>(json['noteNo']),
      date: serializer.fromJson<DateTime>(json['date']),
      saleId: serializer.fromJson<int>(json['saleId']),
      customerId: serializer.fromJson<int?>(json['customerId']),
      taxable: serializer.fromJson<Rational>(json['taxable']),
      cgst: serializer.fromJson<Rational>(json['cgst']),
      sgst: serializer.fromJson<Rational>(json['sgst']),
      igst: serializer.fromJson<Rational>(json['igst']),
      roundOff: serializer.fromJson<Rational>(json['roundOff']),
      total: serializer.fromJson<Rational>(json['total']),
      restockedCost: serializer.fromJson<Rational>(json['restockedCost']),
      refundMode: $CreditNotesTable.$converterrefundModen.fromJson(serializer.fromJson<String?>(json['refundMode'])),
      reason: serializer.fromJson<String>(json['reason']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'noteNo': serializer.toJson<String>(noteNo),
      'date': serializer.toJson<DateTime>(date),
      'saleId': serializer.toJson<int>(saleId),
      'customerId': serializer.toJson<int?>(customerId),
      'taxable': serializer.toJson<Rational>(taxable),
      'cgst': serializer.toJson<Rational>(cgst),
      'sgst': serializer.toJson<Rational>(sgst),
      'igst': serializer.toJson<Rational>(igst),
      'roundOff': serializer.toJson<Rational>(roundOff),
      'total': serializer.toJson<Rational>(total),
      'restockedCost': serializer.toJson<Rational>(restockedCost),
      'refundMode': serializer.toJson<String?>($CreditNotesTable.$converterrefundModen.toJson(refundMode)),
      'reason': serializer.toJson<String>(reason),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CreditNoteRow copyWith({
    int? id,
    String? noteNo,
    DateTime? date,
    int? saleId,
    Value<int?> customerId = const Value.absent(),
    Rational? taxable,
    Rational? cgst,
    Rational? sgst,
    Rational? igst,
    Rational? roundOff,
    Rational? total,
    Rational? restockedCost,
    Value<PayMode?> refundMode = const Value.absent(),
    String? reason,
    DateTime? createdAt,
  }) => CreditNoteRow(
    id: id ?? this.id,
    noteNo: noteNo ?? this.noteNo,
    date: date ?? this.date,
    saleId: saleId ?? this.saleId,
    customerId: customerId.present ? customerId.value : this.customerId,
    taxable: taxable ?? this.taxable,
    cgst: cgst ?? this.cgst,
    sgst: sgst ?? this.sgst,
    igst: igst ?? this.igst,
    roundOff: roundOff ?? this.roundOff,
    total: total ?? this.total,
    restockedCost: restockedCost ?? this.restockedCost,
    refundMode: refundMode.present ? refundMode.value : this.refundMode,
    reason: reason ?? this.reason,
    createdAt: createdAt ?? this.createdAt,
  );
  CreditNoteRow copyWithCompanion(CreditNotesCompanion data) {
    return CreditNoteRow(
      id: data.id.present ? data.id.value : this.id,
      noteNo: data.noteNo.present ? data.noteNo.value : this.noteNo,
      date: data.date.present ? data.date.value : this.date,
      saleId: data.saleId.present ? data.saleId.value : this.saleId,
      customerId: data.customerId.present ? data.customerId.value : this.customerId,
      taxable: data.taxable.present ? data.taxable.value : this.taxable,
      cgst: data.cgst.present ? data.cgst.value : this.cgst,
      sgst: data.sgst.present ? data.sgst.value : this.sgst,
      igst: data.igst.present ? data.igst.value : this.igst,
      roundOff: data.roundOff.present ? data.roundOff.value : this.roundOff,
      total: data.total.present ? data.total.value : this.total,
      restockedCost: data.restockedCost.present ? data.restockedCost.value : this.restockedCost,
      refundMode: data.refundMode.present ? data.refundMode.value : this.refundMode,
      reason: data.reason.present ? data.reason.value : this.reason,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CreditNoteRow(')
          ..write('id: $id, ')
          ..write('noteNo: $noteNo, ')
          ..write('date: $date, ')
          ..write('saleId: $saleId, ')
          ..write('customerId: $customerId, ')
          ..write('taxable: $taxable, ')
          ..write('cgst: $cgst, ')
          ..write('sgst: $sgst, ')
          ..write('igst: $igst, ')
          ..write('roundOff: $roundOff, ')
          ..write('total: $total, ')
          ..write('restockedCost: $restockedCost, ')
          ..write('refundMode: $refundMode, ')
          ..write('reason: $reason, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    noteNo,
    date,
    saleId,
    customerId,
    taxable,
    cgst,
    sgst,
    igst,
    roundOff,
    total,
    restockedCost,
    refundMode,
    reason,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CreditNoteRow &&
          other.id == this.id &&
          other.noteNo == this.noteNo &&
          other.date == this.date &&
          other.saleId == this.saleId &&
          other.customerId == this.customerId &&
          other.taxable == this.taxable &&
          other.cgst == this.cgst &&
          other.sgst == this.sgst &&
          other.igst == this.igst &&
          other.roundOff == this.roundOff &&
          other.total == this.total &&
          other.restockedCost == this.restockedCost &&
          other.refundMode == this.refundMode &&
          other.reason == this.reason &&
          other.createdAt == this.createdAt);
}

class CreditNotesCompanion extends UpdateCompanion<CreditNoteRow> {
  final Value<int> id;
  final Value<String> noteNo;
  final Value<DateTime> date;
  final Value<int> saleId;
  final Value<int?> customerId;
  final Value<Rational> taxable;
  final Value<Rational> cgst;
  final Value<Rational> sgst;
  final Value<Rational> igst;
  final Value<Rational> roundOff;
  final Value<Rational> total;
  final Value<Rational> restockedCost;
  final Value<PayMode?> refundMode;
  final Value<String> reason;
  final Value<DateTime> createdAt;
  const CreditNotesCompanion({
    this.id = const Value.absent(),
    this.noteNo = const Value.absent(),
    this.date = const Value.absent(),
    this.saleId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.taxable = const Value.absent(),
    this.cgst = const Value.absent(),
    this.sgst = const Value.absent(),
    this.igst = const Value.absent(),
    this.roundOff = const Value.absent(),
    this.total = const Value.absent(),
    this.restockedCost = const Value.absent(),
    this.refundMode = const Value.absent(),
    this.reason = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CreditNotesCompanion.insert({
    this.id = const Value.absent(),
    required String noteNo,
    required DateTime date,
    required int saleId,
    this.customerId = const Value.absent(),
    required Rational taxable,
    required Rational cgst,
    required Rational sgst,
    required Rational igst,
    required Rational roundOff,
    required Rational total,
    required Rational restockedCost,
    this.refundMode = const Value.absent(),
    this.reason = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : noteNo = Value(noteNo),
       date = Value(date),
       saleId = Value(saleId),
       taxable = Value(taxable),
       cgst = Value(cgst),
       sgst = Value(sgst),
       igst = Value(igst),
       roundOff = Value(roundOff),
       total = Value(total),
       restockedCost = Value(restockedCost);
  static Insertable<CreditNoteRow> custom({
    Expression<int>? id,
    Expression<String>? noteNo,
    Expression<DateTime>? date,
    Expression<int>? saleId,
    Expression<int>? customerId,
    Expression<String>? taxable,
    Expression<String>? cgst,
    Expression<String>? sgst,
    Expression<String>? igst,
    Expression<String>? roundOff,
    Expression<String>? total,
    Expression<String>? restockedCost,
    Expression<String>? refundMode,
    Expression<String>? reason,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (noteNo != null) 'note_no': noteNo,
      if (date != null) 'date': date,
      if (saleId != null) 'sale_id': saleId,
      if (customerId != null) 'customer_id': customerId,
      if (taxable != null) 'taxable': taxable,
      if (cgst != null) 'cgst': cgst,
      if (sgst != null) 'sgst': sgst,
      if (igst != null) 'igst': igst,
      if (roundOff != null) 'round_off': roundOff,
      if (total != null) 'total': total,
      if (restockedCost != null) 'restocked_cost': restockedCost,
      if (refundMode != null) 'refund_mode': refundMode,
      if (reason != null) 'reason': reason,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CreditNotesCompanion copyWith({
    Value<int>? id,
    Value<String>? noteNo,
    Value<DateTime>? date,
    Value<int>? saleId,
    Value<int?>? customerId,
    Value<Rational>? taxable,
    Value<Rational>? cgst,
    Value<Rational>? sgst,
    Value<Rational>? igst,
    Value<Rational>? roundOff,
    Value<Rational>? total,
    Value<Rational>? restockedCost,
    Value<PayMode?>? refundMode,
    Value<String>? reason,
    Value<DateTime>? createdAt,
  }) {
    return CreditNotesCompanion(
      id: id ?? this.id,
      noteNo: noteNo ?? this.noteNo,
      date: date ?? this.date,
      saleId: saleId ?? this.saleId,
      customerId: customerId ?? this.customerId,
      taxable: taxable ?? this.taxable,
      cgst: cgst ?? this.cgst,
      sgst: sgst ?? this.sgst,
      igst: igst ?? this.igst,
      roundOff: roundOff ?? this.roundOff,
      total: total ?? this.total,
      restockedCost: restockedCost ?? this.restockedCost,
      refundMode: refundMode ?? this.refundMode,
      reason: reason ?? this.reason,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (noteNo.present) {
      map['note_no'] = Variable<String>(noteNo.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (saleId.present) {
      map['sale_id'] = Variable<int>(saleId.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<int>(customerId.value);
    }
    if (taxable.present) {
      map['taxable'] = Variable<String>($CreditNotesTable.$convertertaxable.toSql(taxable.value));
    }
    if (cgst.present) {
      map['cgst'] = Variable<String>($CreditNotesTable.$convertercgst.toSql(cgst.value));
    }
    if (sgst.present) {
      map['sgst'] = Variable<String>($CreditNotesTable.$convertersgst.toSql(sgst.value));
    }
    if (igst.present) {
      map['igst'] = Variable<String>($CreditNotesTable.$converterigst.toSql(igst.value));
    }
    if (roundOff.present) {
      map['round_off'] = Variable<String>($CreditNotesTable.$converterroundOff.toSql(roundOff.value));
    }
    if (total.present) {
      map['total'] = Variable<String>($CreditNotesTable.$convertertotal.toSql(total.value));
    }
    if (restockedCost.present) {
      map['restocked_cost'] = Variable<String>($CreditNotesTable.$converterrestockedCost.toSql(restockedCost.value));
    }
    if (refundMode.present) {
      map['refund_mode'] = Variable<String>($CreditNotesTable.$converterrefundModen.toSql(refundMode.value));
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CreditNotesCompanion(')
          ..write('id: $id, ')
          ..write('noteNo: $noteNo, ')
          ..write('date: $date, ')
          ..write('saleId: $saleId, ')
          ..write('customerId: $customerId, ')
          ..write('taxable: $taxable, ')
          ..write('cgst: $cgst, ')
          ..write('sgst: $sgst, ')
          ..write('igst: $igst, ')
          ..write('roundOff: $roundOff, ')
          ..write('total: $total, ')
          ..write('restockedCost: $restockedCost, ')
          ..write('refundMode: $refundMode, ')
          ..write('reason: $reason, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $CreditNoteLinesTable extends CreditNoteLines with TableInfo<$CreditNoteLinesTable, CreditNoteLineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CreditNoteLinesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _noteIdMeta = const VerificationMeta('noteId');
  @override
  late final GeneratedColumn<int> noteId = GeneratedColumn<int>(
    'note_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES credit_notes (id)'),
  );
  static const VerificationMeta _saleLineIdMeta = const VerificationMeta('saleLineId');
  @override
  late final GeneratedColumn<int> saleLineId = GeneratedColumn<int>(
    'sale_line_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES sale_lines (id)'),
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES items (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> qty = GeneratedColumn<String>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNoteLinesTable.$converterqty);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> stockQty = GeneratedColumn<String>(
    'stock_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNoteLinesTable.$converterstockQty);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> taxable = GeneratedColumn<String>(
    'taxable',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNoteLinesTable.$convertertaxable);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> cgst = GeneratedColumn<String>(
    'cgst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNoteLinesTable.$convertercgst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> sgst = GeneratedColumn<String>(
    'sgst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNoteLinesTable.$convertersgst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> igst = GeneratedColumn<String>(
    'igst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNoteLinesTable.$converterigst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> cost = GeneratedColumn<String>(
    'cost',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($CreditNoteLinesTable.$convertercost);
  static const VerificationMeta _restockedMeta = const VerificationMeta('restocked');
  @override
  late final GeneratedColumn<bool> restocked = GeneratedColumn<bool>(
    'restocked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("restocked" IN (0, 1))'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    noteId,
    saleLineId,
    itemId,
    qty,
    stockQty,
    taxable,
    cgst,
    sgst,
    igst,
    cost,
    restocked,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'credit_note_lines';
  @override
  VerificationContext validateIntegrity(Insertable<CreditNoteLineRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('note_id')) {
      context.handle(_noteIdMeta, noteId.isAcceptableOrUnknown(data['note_id']!, _noteIdMeta));
    } else if (isInserting) {
      context.missing(_noteIdMeta);
    }
    if (data.containsKey('sale_line_id')) {
      context.handle(_saleLineIdMeta, saleLineId.isAcceptableOrUnknown(data['sale_line_id']!, _saleLineIdMeta));
    } else if (isInserting) {
      context.missing(_saleLineIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('restocked')) {
      context.handle(_restockedMeta, restocked.isAcceptableOrUnknown(data['restocked']!, _restockedMeta));
    } else if (isInserting) {
      context.missing(_restockedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CreditNoteLineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CreditNoteLineRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      noteId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}note_id'])!,
      saleLineId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sale_line_id'])!,
      itemId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}item_id'])!,
      qty: $CreditNoteLinesTable.$converterqty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}qty'])!,
      ),
      stockQty: $CreditNoteLinesTable.$converterstockQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}stock_qty'])!,
      ),
      taxable: $CreditNoteLinesTable.$convertertaxable.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}taxable'])!,
      ),
      cgst: $CreditNoteLinesTable.$convertercgst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}cgst'])!,
      ),
      sgst: $CreditNoteLinesTable.$convertersgst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sgst'])!,
      ),
      igst: $CreditNoteLinesTable.$converterigst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}igst'])!,
      ),
      cost: $CreditNoteLinesTable.$convertercost.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}cost'])!,
      ),
      restocked: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}restocked'])!,
    );
  }

  @override
  $CreditNoteLinesTable createAlias(String alias) {
    return $CreditNoteLinesTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converterqty = _r;
  static TypeConverter<Rational, String> $converterstockQty = _r;
  static TypeConverter<Rational, String> $convertertaxable = _r;
  static TypeConverter<Rational, String> $convertercgst = _r;
  static TypeConverter<Rational, String> $convertersgst = _r;
  static TypeConverter<Rational, String> $converterigst = _r;
  static TypeConverter<Rational, String> $convertercost = _r;
}

class CreditNoteLineRow extends DataClass implements Insertable<CreditNoteLineRow> {
  final int id;
  final int noteId;
  final int saleLineId;
  final int itemId;

  /// In the bill's unit, and in the item's stock unit.
  final Rational qty;
  final Rational stockQty;
  final Rational taxable;
  final Rational cgst;
  final Rational sgst;
  final Rational igst;

  /// Share of the line's cost of goods; restocked = went back to stock.
  final Rational cost;
  final bool restocked;
  const CreditNoteLineRow({
    required this.id,
    required this.noteId,
    required this.saleLineId,
    required this.itemId,
    required this.qty,
    required this.stockQty,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.cost,
    required this.restocked,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['note_id'] = Variable<int>(noteId);
    map['sale_line_id'] = Variable<int>(saleLineId);
    map['item_id'] = Variable<int>(itemId);
    {
      map['qty'] = Variable<String>($CreditNoteLinesTable.$converterqty.toSql(qty));
    }
    {
      map['stock_qty'] = Variable<String>($CreditNoteLinesTable.$converterstockQty.toSql(stockQty));
    }
    {
      map['taxable'] = Variable<String>($CreditNoteLinesTable.$convertertaxable.toSql(taxable));
    }
    {
      map['cgst'] = Variable<String>($CreditNoteLinesTable.$convertercgst.toSql(cgst));
    }
    {
      map['sgst'] = Variable<String>($CreditNoteLinesTable.$convertersgst.toSql(sgst));
    }
    {
      map['igst'] = Variable<String>($CreditNoteLinesTable.$converterigst.toSql(igst));
    }
    {
      map['cost'] = Variable<String>($CreditNoteLinesTable.$convertercost.toSql(cost));
    }
    map['restocked'] = Variable<bool>(restocked);
    return map;
  }

  CreditNoteLinesCompanion toCompanion(bool nullToAbsent) {
    return CreditNoteLinesCompanion(
      id: Value(id),
      noteId: Value(noteId),
      saleLineId: Value(saleLineId),
      itemId: Value(itemId),
      qty: Value(qty),
      stockQty: Value(stockQty),
      taxable: Value(taxable),
      cgst: Value(cgst),
      sgst: Value(sgst),
      igst: Value(igst),
      cost: Value(cost),
      restocked: Value(restocked),
    );
  }

  factory CreditNoteLineRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CreditNoteLineRow(
      id: serializer.fromJson<int>(json['id']),
      noteId: serializer.fromJson<int>(json['noteId']),
      saleLineId: serializer.fromJson<int>(json['saleLineId']),
      itemId: serializer.fromJson<int>(json['itemId']),
      qty: serializer.fromJson<Rational>(json['qty']),
      stockQty: serializer.fromJson<Rational>(json['stockQty']),
      taxable: serializer.fromJson<Rational>(json['taxable']),
      cgst: serializer.fromJson<Rational>(json['cgst']),
      sgst: serializer.fromJson<Rational>(json['sgst']),
      igst: serializer.fromJson<Rational>(json['igst']),
      cost: serializer.fromJson<Rational>(json['cost']),
      restocked: serializer.fromJson<bool>(json['restocked']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'noteId': serializer.toJson<int>(noteId),
      'saleLineId': serializer.toJson<int>(saleLineId),
      'itemId': serializer.toJson<int>(itemId),
      'qty': serializer.toJson<Rational>(qty),
      'stockQty': serializer.toJson<Rational>(stockQty),
      'taxable': serializer.toJson<Rational>(taxable),
      'cgst': serializer.toJson<Rational>(cgst),
      'sgst': serializer.toJson<Rational>(sgst),
      'igst': serializer.toJson<Rational>(igst),
      'cost': serializer.toJson<Rational>(cost),
      'restocked': serializer.toJson<bool>(restocked),
    };
  }

  CreditNoteLineRow copyWith({
    int? id,
    int? noteId,
    int? saleLineId,
    int? itemId,
    Rational? qty,
    Rational? stockQty,
    Rational? taxable,
    Rational? cgst,
    Rational? sgst,
    Rational? igst,
    Rational? cost,
    bool? restocked,
  }) => CreditNoteLineRow(
    id: id ?? this.id,
    noteId: noteId ?? this.noteId,
    saleLineId: saleLineId ?? this.saleLineId,
    itemId: itemId ?? this.itemId,
    qty: qty ?? this.qty,
    stockQty: stockQty ?? this.stockQty,
    taxable: taxable ?? this.taxable,
    cgst: cgst ?? this.cgst,
    sgst: sgst ?? this.sgst,
    igst: igst ?? this.igst,
    cost: cost ?? this.cost,
    restocked: restocked ?? this.restocked,
  );
  CreditNoteLineRow copyWithCompanion(CreditNoteLinesCompanion data) {
    return CreditNoteLineRow(
      id: data.id.present ? data.id.value : this.id,
      noteId: data.noteId.present ? data.noteId.value : this.noteId,
      saleLineId: data.saleLineId.present ? data.saleLineId.value : this.saleLineId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      qty: data.qty.present ? data.qty.value : this.qty,
      stockQty: data.stockQty.present ? data.stockQty.value : this.stockQty,
      taxable: data.taxable.present ? data.taxable.value : this.taxable,
      cgst: data.cgst.present ? data.cgst.value : this.cgst,
      sgst: data.sgst.present ? data.sgst.value : this.sgst,
      igst: data.igst.present ? data.igst.value : this.igst,
      cost: data.cost.present ? data.cost.value : this.cost,
      restocked: data.restocked.present ? data.restocked.value : this.restocked,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CreditNoteLineRow(')
          ..write('id: $id, ')
          ..write('noteId: $noteId, ')
          ..write('saleLineId: $saleLineId, ')
          ..write('itemId: $itemId, ')
          ..write('qty: $qty, ')
          ..write('stockQty: $stockQty, ')
          ..write('taxable: $taxable, ')
          ..write('cgst: $cgst, ')
          ..write('sgst: $sgst, ')
          ..write('igst: $igst, ')
          ..write('cost: $cost, ')
          ..write('restocked: $restocked')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, noteId, saleLineId, itemId, qty, stockQty, taxable, cgst, sgst, igst, cost, restocked);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CreditNoteLineRow &&
          other.id == this.id &&
          other.noteId == this.noteId &&
          other.saleLineId == this.saleLineId &&
          other.itemId == this.itemId &&
          other.qty == this.qty &&
          other.stockQty == this.stockQty &&
          other.taxable == this.taxable &&
          other.cgst == this.cgst &&
          other.sgst == this.sgst &&
          other.igst == this.igst &&
          other.cost == this.cost &&
          other.restocked == this.restocked);
}

class CreditNoteLinesCompanion extends UpdateCompanion<CreditNoteLineRow> {
  final Value<int> id;
  final Value<int> noteId;
  final Value<int> saleLineId;
  final Value<int> itemId;
  final Value<Rational> qty;
  final Value<Rational> stockQty;
  final Value<Rational> taxable;
  final Value<Rational> cgst;
  final Value<Rational> sgst;
  final Value<Rational> igst;
  final Value<Rational> cost;
  final Value<bool> restocked;
  const CreditNoteLinesCompanion({
    this.id = const Value.absent(),
    this.noteId = const Value.absent(),
    this.saleLineId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.qty = const Value.absent(),
    this.stockQty = const Value.absent(),
    this.taxable = const Value.absent(),
    this.cgst = const Value.absent(),
    this.sgst = const Value.absent(),
    this.igst = const Value.absent(),
    this.cost = const Value.absent(),
    this.restocked = const Value.absent(),
  });
  CreditNoteLinesCompanion.insert({
    this.id = const Value.absent(),
    required int noteId,
    required int saleLineId,
    required int itemId,
    required Rational qty,
    required Rational stockQty,
    required Rational taxable,
    required Rational cgst,
    required Rational sgst,
    required Rational igst,
    required Rational cost,
    required bool restocked,
  }) : noteId = Value(noteId),
       saleLineId = Value(saleLineId),
       itemId = Value(itemId),
       qty = Value(qty),
       stockQty = Value(stockQty),
       taxable = Value(taxable),
       cgst = Value(cgst),
       sgst = Value(sgst),
       igst = Value(igst),
       cost = Value(cost),
       restocked = Value(restocked);
  static Insertable<CreditNoteLineRow> custom({
    Expression<int>? id,
    Expression<int>? noteId,
    Expression<int>? saleLineId,
    Expression<int>? itemId,
    Expression<String>? qty,
    Expression<String>? stockQty,
    Expression<String>? taxable,
    Expression<String>? cgst,
    Expression<String>? sgst,
    Expression<String>? igst,
    Expression<String>? cost,
    Expression<bool>? restocked,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (noteId != null) 'note_id': noteId,
      if (saleLineId != null) 'sale_line_id': saleLineId,
      if (itemId != null) 'item_id': itemId,
      if (qty != null) 'qty': qty,
      if (stockQty != null) 'stock_qty': stockQty,
      if (taxable != null) 'taxable': taxable,
      if (cgst != null) 'cgst': cgst,
      if (sgst != null) 'sgst': sgst,
      if (igst != null) 'igst': igst,
      if (cost != null) 'cost': cost,
      if (restocked != null) 'restocked': restocked,
    });
  }

  CreditNoteLinesCompanion copyWith({
    Value<int>? id,
    Value<int>? noteId,
    Value<int>? saleLineId,
    Value<int>? itemId,
    Value<Rational>? qty,
    Value<Rational>? stockQty,
    Value<Rational>? taxable,
    Value<Rational>? cgst,
    Value<Rational>? sgst,
    Value<Rational>? igst,
    Value<Rational>? cost,
    Value<bool>? restocked,
  }) {
    return CreditNoteLinesCompanion(
      id: id ?? this.id,
      noteId: noteId ?? this.noteId,
      saleLineId: saleLineId ?? this.saleLineId,
      itemId: itemId ?? this.itemId,
      qty: qty ?? this.qty,
      stockQty: stockQty ?? this.stockQty,
      taxable: taxable ?? this.taxable,
      cgst: cgst ?? this.cgst,
      sgst: sgst ?? this.sgst,
      igst: igst ?? this.igst,
      cost: cost ?? this.cost,
      restocked: restocked ?? this.restocked,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (noteId.present) {
      map['note_id'] = Variable<int>(noteId.value);
    }
    if (saleLineId.present) {
      map['sale_line_id'] = Variable<int>(saleLineId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (qty.present) {
      map['qty'] = Variable<String>($CreditNoteLinesTable.$converterqty.toSql(qty.value));
    }
    if (stockQty.present) {
      map['stock_qty'] = Variable<String>($CreditNoteLinesTable.$converterstockQty.toSql(stockQty.value));
    }
    if (taxable.present) {
      map['taxable'] = Variable<String>($CreditNoteLinesTable.$convertertaxable.toSql(taxable.value));
    }
    if (cgst.present) {
      map['cgst'] = Variable<String>($CreditNoteLinesTable.$convertercgst.toSql(cgst.value));
    }
    if (sgst.present) {
      map['sgst'] = Variable<String>($CreditNoteLinesTable.$convertersgst.toSql(sgst.value));
    }
    if (igst.present) {
      map['igst'] = Variable<String>($CreditNoteLinesTable.$converterigst.toSql(igst.value));
    }
    if (cost.present) {
      map['cost'] = Variable<String>($CreditNoteLinesTable.$convertercost.toSql(cost.value));
    }
    if (restocked.present) {
      map['restocked'] = Variable<bool>(restocked.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CreditNoteLinesCompanion(')
          ..write('id: $id, ')
          ..write('noteId: $noteId, ')
          ..write('saleLineId: $saleLineId, ')
          ..write('itemId: $itemId, ')
          ..write('qty: $qty, ')
          ..write('stockQty: $stockQty, ')
          ..write('taxable: $taxable, ')
          ..write('cgst: $cgst, ')
          ..write('sgst: $sgst, ')
          ..write('igst: $igst, ')
          ..write('cost: $cost, ')
          ..write('restocked: $restocked')
          ..write(')'))
        .toString();
  }
}

class $DebitNotesTable extends DebitNotes with TableInfo<$DebitNotesTable, DebitNoteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DebitNotesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _noteNoMeta = const VerificationMeta('noteNo');
  @override
  late final GeneratedColumn<String> noteNo = GeneratedColumn<String>(
    'note_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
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
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<int> billId = GeneratedColumn<int>(
    'bill_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES purchase_bills (id)'),
  );
  static const VerificationMeta _supplierIdMeta = const VerificationMeta('supplierId');
  @override
  late final GeneratedColumn<int> supplierId = GeneratedColumn<int>(
    'supplier_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES suppliers (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> taxable = GeneratedColumn<String>(
    'taxable',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($DebitNotesTable.$convertertaxable);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> gst = GeneratedColumn<String>(
    'gst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($DebitNotesTable.$convertergst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> total = GeneratedColumn<String>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($DebitNotesTable.$convertertotal);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> stockValue = GeneratedColumn<String>(
    'stock_value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($DebitNotesTable.$converterstockValue);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> loss = GeneratedColumn<String>(
    'loss',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($DebitNotesTable.$converterloss);
  static const VerificationMeta _settlementMeta = const VerificationMeta('settlement');
  @override
  late final GeneratedColumn<String> settlement = GeneratedColumn<String>(
    'settlement',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('refund'),
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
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
    noteNo,
    date,
    billId,
    supplierId,
    taxable,
    gst,
    total,
    stockValue,
    loss,
    settlement,
    reason,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'debit_notes';
  @override
  VerificationContext validateIntegrity(Insertable<DebitNoteRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('note_no')) {
      context.handle(_noteNoMeta, noteNo.isAcceptableOrUnknown(data['note_no']!, _noteNoMeta));
    } else if (isInserting) {
      context.missing(_noteNoMeta);
    }
    if (data.containsKey('date')) {
      context.handle(_dateMeta, date.isAcceptableOrUnknown(data['date']!, _dateMeta));
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('bill_id')) {
      context.handle(_billIdMeta, billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta));
    } else if (isInserting) {
      context.missing(_billIdMeta);
    }
    if (data.containsKey('supplier_id')) {
      context.handle(_supplierIdMeta, supplierId.isAcceptableOrUnknown(data['supplier_id']!, _supplierIdMeta));
    }
    if (data.containsKey('settlement')) {
      context.handle(_settlementMeta, settlement.isAcceptableOrUnknown(data['settlement']!, _settlementMeta));
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta, reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DebitNoteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DebitNoteRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      noteNo: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note_no'])!,
      date: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}date'])!,
      billId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}bill_id'])!,
      supplierId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}supplier_id']),
      taxable: $DebitNotesTable.$convertertaxable.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}taxable'])!,
      ),
      gst: $DebitNotesTable.$convertergst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gst'])!,
      ),
      total: $DebitNotesTable.$convertertotal.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}total'])!,
      ),
      stockValue: $DebitNotesTable.$converterstockValue.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}stock_value'])!,
      ),
      loss: $DebitNotesTable.$converterloss.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}loss'])!,
      ),
      settlement: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}settlement'])!,
      reason: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reason'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $DebitNotesTable createAlias(String alias) {
    return $DebitNotesTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $convertertaxable = _r;
  static TypeConverter<Rational, String> $convertergst = _r;
  static TypeConverter<Rational, String> $convertertotal = _r;
  static TypeConverter<Rational, String> $converterstockValue = _r;
  static TypeConverter<Rational, String> $converterloss = _r;
}

class DebitNoteRow extends DataClass implements Insertable<DebitNoteRow> {
  final int id;
  final String noteNo;
  final DateTime date;
  final int billId;
  final int? supplierId;
  final Rational taxable;
  final Rational gst;

  /// Amount the supplier gives back (taxable + GST, rounded to paise).
  final Rational total;

  /// Stock value that left (landed cost, incl. freight share).
  final Rational stockValue;

  /// stockValue − cost recovered (usually the freight share): a loss.
  final Rational loss;
  final String settlement;
  final String reason;
  final DateTime createdAt;
  const DebitNoteRow({
    required this.id,
    required this.noteNo,
    required this.date,
    required this.billId,
    this.supplierId,
    required this.taxable,
    required this.gst,
    required this.total,
    required this.stockValue,
    required this.loss,
    required this.settlement,
    required this.reason,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['note_no'] = Variable<String>(noteNo);
    map['date'] = Variable<DateTime>(date);
    map['bill_id'] = Variable<int>(billId);
    if (!nullToAbsent || supplierId != null) {
      map['supplier_id'] = Variable<int>(supplierId);
    }
    {
      map['taxable'] = Variable<String>($DebitNotesTable.$convertertaxable.toSql(taxable));
    }
    {
      map['gst'] = Variable<String>($DebitNotesTable.$convertergst.toSql(gst));
    }
    {
      map['total'] = Variable<String>($DebitNotesTable.$convertertotal.toSql(total));
    }
    {
      map['stock_value'] = Variable<String>($DebitNotesTable.$converterstockValue.toSql(stockValue));
    }
    {
      map['loss'] = Variable<String>($DebitNotesTable.$converterloss.toSql(loss));
    }
    map['settlement'] = Variable<String>(settlement);
    map['reason'] = Variable<String>(reason);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DebitNotesCompanion toCompanion(bool nullToAbsent) {
    return DebitNotesCompanion(
      id: Value(id),
      noteNo: Value(noteNo),
      date: Value(date),
      billId: Value(billId),
      supplierId: supplierId == null && nullToAbsent ? const Value.absent() : Value(supplierId),
      taxable: Value(taxable),
      gst: Value(gst),
      total: Value(total),
      stockValue: Value(stockValue),
      loss: Value(loss),
      settlement: Value(settlement),
      reason: Value(reason),
      createdAt: Value(createdAt),
    );
  }

  factory DebitNoteRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DebitNoteRow(
      id: serializer.fromJson<int>(json['id']),
      noteNo: serializer.fromJson<String>(json['noteNo']),
      date: serializer.fromJson<DateTime>(json['date']),
      billId: serializer.fromJson<int>(json['billId']),
      supplierId: serializer.fromJson<int?>(json['supplierId']),
      taxable: serializer.fromJson<Rational>(json['taxable']),
      gst: serializer.fromJson<Rational>(json['gst']),
      total: serializer.fromJson<Rational>(json['total']),
      stockValue: serializer.fromJson<Rational>(json['stockValue']),
      loss: serializer.fromJson<Rational>(json['loss']),
      settlement: serializer.fromJson<String>(json['settlement']),
      reason: serializer.fromJson<String>(json['reason']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'noteNo': serializer.toJson<String>(noteNo),
      'date': serializer.toJson<DateTime>(date),
      'billId': serializer.toJson<int>(billId),
      'supplierId': serializer.toJson<int?>(supplierId),
      'taxable': serializer.toJson<Rational>(taxable),
      'gst': serializer.toJson<Rational>(gst),
      'total': serializer.toJson<Rational>(total),
      'stockValue': serializer.toJson<Rational>(stockValue),
      'loss': serializer.toJson<Rational>(loss),
      'settlement': serializer.toJson<String>(settlement),
      'reason': serializer.toJson<String>(reason),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DebitNoteRow copyWith({
    int? id,
    String? noteNo,
    DateTime? date,
    int? billId,
    Value<int?> supplierId = const Value.absent(),
    Rational? taxable,
    Rational? gst,
    Rational? total,
    Rational? stockValue,
    Rational? loss,
    String? settlement,
    String? reason,
    DateTime? createdAt,
  }) => DebitNoteRow(
    id: id ?? this.id,
    noteNo: noteNo ?? this.noteNo,
    date: date ?? this.date,
    billId: billId ?? this.billId,
    supplierId: supplierId.present ? supplierId.value : this.supplierId,
    taxable: taxable ?? this.taxable,
    gst: gst ?? this.gst,
    total: total ?? this.total,
    stockValue: stockValue ?? this.stockValue,
    loss: loss ?? this.loss,
    settlement: settlement ?? this.settlement,
    reason: reason ?? this.reason,
    createdAt: createdAt ?? this.createdAt,
  );
  DebitNoteRow copyWithCompanion(DebitNotesCompanion data) {
    return DebitNoteRow(
      id: data.id.present ? data.id.value : this.id,
      noteNo: data.noteNo.present ? data.noteNo.value : this.noteNo,
      date: data.date.present ? data.date.value : this.date,
      billId: data.billId.present ? data.billId.value : this.billId,
      supplierId: data.supplierId.present ? data.supplierId.value : this.supplierId,
      taxable: data.taxable.present ? data.taxable.value : this.taxable,
      gst: data.gst.present ? data.gst.value : this.gst,
      total: data.total.present ? data.total.value : this.total,
      stockValue: data.stockValue.present ? data.stockValue.value : this.stockValue,
      loss: data.loss.present ? data.loss.value : this.loss,
      settlement: data.settlement.present ? data.settlement.value : this.settlement,
      reason: data.reason.present ? data.reason.value : this.reason,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DebitNoteRow(')
          ..write('id: $id, ')
          ..write('noteNo: $noteNo, ')
          ..write('date: $date, ')
          ..write('billId: $billId, ')
          ..write('supplierId: $supplierId, ')
          ..write('taxable: $taxable, ')
          ..write('gst: $gst, ')
          ..write('total: $total, ')
          ..write('stockValue: $stockValue, ')
          ..write('loss: $loss, ')
          ..write('settlement: $settlement, ')
          ..write('reason: $reason, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    noteNo,
    date,
    billId,
    supplierId,
    taxable,
    gst,
    total,
    stockValue,
    loss,
    settlement,
    reason,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DebitNoteRow &&
          other.id == this.id &&
          other.noteNo == this.noteNo &&
          other.date == this.date &&
          other.billId == this.billId &&
          other.supplierId == this.supplierId &&
          other.taxable == this.taxable &&
          other.gst == this.gst &&
          other.total == this.total &&
          other.stockValue == this.stockValue &&
          other.loss == this.loss &&
          other.settlement == this.settlement &&
          other.reason == this.reason &&
          other.createdAt == this.createdAt);
}

class DebitNotesCompanion extends UpdateCompanion<DebitNoteRow> {
  final Value<int> id;
  final Value<String> noteNo;
  final Value<DateTime> date;
  final Value<int> billId;
  final Value<int?> supplierId;
  final Value<Rational> taxable;
  final Value<Rational> gst;
  final Value<Rational> total;
  final Value<Rational> stockValue;
  final Value<Rational> loss;
  final Value<String> settlement;
  final Value<String> reason;
  final Value<DateTime> createdAt;
  const DebitNotesCompanion({
    this.id = const Value.absent(),
    this.noteNo = const Value.absent(),
    this.date = const Value.absent(),
    this.billId = const Value.absent(),
    this.supplierId = const Value.absent(),
    this.taxable = const Value.absent(),
    this.gst = const Value.absent(),
    this.total = const Value.absent(),
    this.stockValue = const Value.absent(),
    this.loss = const Value.absent(),
    this.settlement = const Value.absent(),
    this.reason = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DebitNotesCompanion.insert({
    this.id = const Value.absent(),
    required String noteNo,
    required DateTime date,
    required int billId,
    this.supplierId = const Value.absent(),
    required Rational taxable,
    required Rational gst,
    required Rational total,
    required Rational stockValue,
    required Rational loss,
    this.settlement = const Value.absent(),
    this.reason = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : noteNo = Value(noteNo),
       date = Value(date),
       billId = Value(billId),
       taxable = Value(taxable),
       gst = Value(gst),
       total = Value(total),
       stockValue = Value(stockValue),
       loss = Value(loss);
  static Insertable<DebitNoteRow> custom({
    Expression<int>? id,
    Expression<String>? noteNo,
    Expression<DateTime>? date,
    Expression<int>? billId,
    Expression<int>? supplierId,
    Expression<String>? taxable,
    Expression<String>? gst,
    Expression<String>? total,
    Expression<String>? stockValue,
    Expression<String>? loss,
    Expression<String>? settlement,
    Expression<String>? reason,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (noteNo != null) 'note_no': noteNo,
      if (date != null) 'date': date,
      if (billId != null) 'bill_id': billId,
      if (supplierId != null) 'supplier_id': supplierId,
      if (taxable != null) 'taxable': taxable,
      if (gst != null) 'gst': gst,
      if (total != null) 'total': total,
      if (stockValue != null) 'stock_value': stockValue,
      if (loss != null) 'loss': loss,
      if (settlement != null) 'settlement': settlement,
      if (reason != null) 'reason': reason,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DebitNotesCompanion copyWith({
    Value<int>? id,
    Value<String>? noteNo,
    Value<DateTime>? date,
    Value<int>? billId,
    Value<int?>? supplierId,
    Value<Rational>? taxable,
    Value<Rational>? gst,
    Value<Rational>? total,
    Value<Rational>? stockValue,
    Value<Rational>? loss,
    Value<String>? settlement,
    Value<String>? reason,
    Value<DateTime>? createdAt,
  }) {
    return DebitNotesCompanion(
      id: id ?? this.id,
      noteNo: noteNo ?? this.noteNo,
      date: date ?? this.date,
      billId: billId ?? this.billId,
      supplierId: supplierId ?? this.supplierId,
      taxable: taxable ?? this.taxable,
      gst: gst ?? this.gst,
      total: total ?? this.total,
      stockValue: stockValue ?? this.stockValue,
      loss: loss ?? this.loss,
      settlement: settlement ?? this.settlement,
      reason: reason ?? this.reason,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (noteNo.present) {
      map['note_no'] = Variable<String>(noteNo.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (billId.present) {
      map['bill_id'] = Variable<int>(billId.value);
    }
    if (supplierId.present) {
      map['supplier_id'] = Variable<int>(supplierId.value);
    }
    if (taxable.present) {
      map['taxable'] = Variable<String>($DebitNotesTable.$convertertaxable.toSql(taxable.value));
    }
    if (gst.present) {
      map['gst'] = Variable<String>($DebitNotesTable.$convertergst.toSql(gst.value));
    }
    if (total.present) {
      map['total'] = Variable<String>($DebitNotesTable.$convertertotal.toSql(total.value));
    }
    if (stockValue.present) {
      map['stock_value'] = Variable<String>($DebitNotesTable.$converterstockValue.toSql(stockValue.value));
    }
    if (loss.present) {
      map['loss'] = Variable<String>($DebitNotesTable.$converterloss.toSql(loss.value));
    }
    if (settlement.present) {
      map['settlement'] = Variable<String>(settlement.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DebitNotesCompanion(')
          ..write('id: $id, ')
          ..write('noteNo: $noteNo, ')
          ..write('date: $date, ')
          ..write('billId: $billId, ')
          ..write('supplierId: $supplierId, ')
          ..write('taxable: $taxable, ')
          ..write('gst: $gst, ')
          ..write('total: $total, ')
          ..write('stockValue: $stockValue, ')
          ..write('loss: $loss, ')
          ..write('settlement: $settlement, ')
          ..write('reason: $reason, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $DebitNoteLinesTable extends DebitNoteLines with TableInfo<$DebitNoteLinesTable, DebitNoteLineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DebitNoteLinesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _noteIdMeta = const VerificationMeta('noteId');
  @override
  late final GeneratedColumn<int> noteId = GeneratedColumn<int>(
    'note_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES debit_notes (id)'),
  );
  static const VerificationMeta _billLineIdMeta = const VerificationMeta('billLineId');
  @override
  late final GeneratedColumn<int> billLineId = GeneratedColumn<int>(
    'bill_line_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES purchase_bill_lines (id)'),
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES items (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> qty = GeneratedColumn<String>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($DebitNoteLinesTable.$converterqty);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> stockQty = GeneratedColumn<String>(
    'stock_qty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($DebitNoteLinesTable.$converterstockQty);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> taxable = GeneratedColumn<String>(
    'taxable',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($DebitNoteLinesTable.$convertertaxable);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> gst = GeneratedColumn<String>(
    'gst',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($DebitNoteLinesTable.$convertergst);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> stockValue = GeneratedColumn<String>(
    'stock_value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($DebitNoteLinesTable.$converterstockValue);
  @override
  List<GeneratedColumn> get $columns => [id, noteId, billLineId, itemId, qty, stockQty, taxable, gst, stockValue];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'debit_note_lines';
  @override
  VerificationContext validateIntegrity(Insertable<DebitNoteLineRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('note_id')) {
      context.handle(_noteIdMeta, noteId.isAcceptableOrUnknown(data['note_id']!, _noteIdMeta));
    } else if (isInserting) {
      context.missing(_noteIdMeta);
    }
    if (data.containsKey('bill_line_id')) {
      context.handle(_billLineIdMeta, billLineId.isAcceptableOrUnknown(data['bill_line_id']!, _billLineIdMeta));
    } else if (isInserting) {
      context.missing(_billLineIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DebitNoteLineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DebitNoteLineRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      noteId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}note_id'])!,
      billLineId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}bill_line_id'])!,
      itemId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}item_id'])!,
      qty: $DebitNoteLinesTable.$converterqty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}qty'])!,
      ),
      stockQty: $DebitNoteLinesTable.$converterstockQty.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}stock_qty'])!,
      ),
      taxable: $DebitNoteLinesTable.$convertertaxable.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}taxable'])!,
      ),
      gst: $DebitNoteLinesTable.$convertergst.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gst'])!,
      ),
      stockValue: $DebitNoteLinesTable.$converterstockValue.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}stock_value'])!,
      ),
    );
  }

  @override
  $DebitNoteLinesTable createAlias(String alias) {
    return $DebitNoteLinesTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converterqty = _r;
  static TypeConverter<Rational, String> $converterstockQty = _r;
  static TypeConverter<Rational, String> $convertertaxable = _r;
  static TypeConverter<Rational, String> $convertergst = _r;
  static TypeConverter<Rational, String> $converterstockValue = _r;
}

class DebitNoteLineRow extends DataClass implements Insertable<DebitNoteLineRow> {
  final int id;
  final int noteId;
  final int billLineId;
  final int itemId;
  final Rational qty;
  final Rational stockQty;
  final Rational taxable;
  final Rational gst;
  final Rational stockValue;
  const DebitNoteLineRow({
    required this.id,
    required this.noteId,
    required this.billLineId,
    required this.itemId,
    required this.qty,
    required this.stockQty,
    required this.taxable,
    required this.gst,
    required this.stockValue,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['note_id'] = Variable<int>(noteId);
    map['bill_line_id'] = Variable<int>(billLineId);
    map['item_id'] = Variable<int>(itemId);
    {
      map['qty'] = Variable<String>($DebitNoteLinesTable.$converterqty.toSql(qty));
    }
    {
      map['stock_qty'] = Variable<String>($DebitNoteLinesTable.$converterstockQty.toSql(stockQty));
    }
    {
      map['taxable'] = Variable<String>($DebitNoteLinesTable.$convertertaxable.toSql(taxable));
    }
    {
      map['gst'] = Variable<String>($DebitNoteLinesTable.$convertergst.toSql(gst));
    }
    {
      map['stock_value'] = Variable<String>($DebitNoteLinesTable.$converterstockValue.toSql(stockValue));
    }
    return map;
  }

  DebitNoteLinesCompanion toCompanion(bool nullToAbsent) {
    return DebitNoteLinesCompanion(
      id: Value(id),
      noteId: Value(noteId),
      billLineId: Value(billLineId),
      itemId: Value(itemId),
      qty: Value(qty),
      stockQty: Value(stockQty),
      taxable: Value(taxable),
      gst: Value(gst),
      stockValue: Value(stockValue),
    );
  }

  factory DebitNoteLineRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DebitNoteLineRow(
      id: serializer.fromJson<int>(json['id']),
      noteId: serializer.fromJson<int>(json['noteId']),
      billLineId: serializer.fromJson<int>(json['billLineId']),
      itemId: serializer.fromJson<int>(json['itemId']),
      qty: serializer.fromJson<Rational>(json['qty']),
      stockQty: serializer.fromJson<Rational>(json['stockQty']),
      taxable: serializer.fromJson<Rational>(json['taxable']),
      gst: serializer.fromJson<Rational>(json['gst']),
      stockValue: serializer.fromJson<Rational>(json['stockValue']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'noteId': serializer.toJson<int>(noteId),
      'billLineId': serializer.toJson<int>(billLineId),
      'itemId': serializer.toJson<int>(itemId),
      'qty': serializer.toJson<Rational>(qty),
      'stockQty': serializer.toJson<Rational>(stockQty),
      'taxable': serializer.toJson<Rational>(taxable),
      'gst': serializer.toJson<Rational>(gst),
      'stockValue': serializer.toJson<Rational>(stockValue),
    };
  }

  DebitNoteLineRow copyWith({
    int? id,
    int? noteId,
    int? billLineId,
    int? itemId,
    Rational? qty,
    Rational? stockQty,
    Rational? taxable,
    Rational? gst,
    Rational? stockValue,
  }) => DebitNoteLineRow(
    id: id ?? this.id,
    noteId: noteId ?? this.noteId,
    billLineId: billLineId ?? this.billLineId,
    itemId: itemId ?? this.itemId,
    qty: qty ?? this.qty,
    stockQty: stockQty ?? this.stockQty,
    taxable: taxable ?? this.taxable,
    gst: gst ?? this.gst,
    stockValue: stockValue ?? this.stockValue,
  );
  DebitNoteLineRow copyWithCompanion(DebitNoteLinesCompanion data) {
    return DebitNoteLineRow(
      id: data.id.present ? data.id.value : this.id,
      noteId: data.noteId.present ? data.noteId.value : this.noteId,
      billLineId: data.billLineId.present ? data.billLineId.value : this.billLineId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      qty: data.qty.present ? data.qty.value : this.qty,
      stockQty: data.stockQty.present ? data.stockQty.value : this.stockQty,
      taxable: data.taxable.present ? data.taxable.value : this.taxable,
      gst: data.gst.present ? data.gst.value : this.gst,
      stockValue: data.stockValue.present ? data.stockValue.value : this.stockValue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DebitNoteLineRow(')
          ..write('id: $id, ')
          ..write('noteId: $noteId, ')
          ..write('billLineId: $billLineId, ')
          ..write('itemId: $itemId, ')
          ..write('qty: $qty, ')
          ..write('stockQty: $stockQty, ')
          ..write('taxable: $taxable, ')
          ..write('gst: $gst, ')
          ..write('stockValue: $stockValue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, noteId, billLineId, itemId, qty, stockQty, taxable, gst, stockValue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DebitNoteLineRow &&
          other.id == this.id &&
          other.noteId == this.noteId &&
          other.billLineId == this.billLineId &&
          other.itemId == this.itemId &&
          other.qty == this.qty &&
          other.stockQty == this.stockQty &&
          other.taxable == this.taxable &&
          other.gst == this.gst &&
          other.stockValue == this.stockValue);
}

class DebitNoteLinesCompanion extends UpdateCompanion<DebitNoteLineRow> {
  final Value<int> id;
  final Value<int> noteId;
  final Value<int> billLineId;
  final Value<int> itemId;
  final Value<Rational> qty;
  final Value<Rational> stockQty;
  final Value<Rational> taxable;
  final Value<Rational> gst;
  final Value<Rational> stockValue;
  const DebitNoteLinesCompanion({
    this.id = const Value.absent(),
    this.noteId = const Value.absent(),
    this.billLineId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.qty = const Value.absent(),
    this.stockQty = const Value.absent(),
    this.taxable = const Value.absent(),
    this.gst = const Value.absent(),
    this.stockValue = const Value.absent(),
  });
  DebitNoteLinesCompanion.insert({
    this.id = const Value.absent(),
    required int noteId,
    required int billLineId,
    required int itemId,
    required Rational qty,
    required Rational stockQty,
    required Rational taxable,
    required Rational gst,
    required Rational stockValue,
  }) : noteId = Value(noteId),
       billLineId = Value(billLineId),
       itemId = Value(itemId),
       qty = Value(qty),
       stockQty = Value(stockQty),
       taxable = Value(taxable),
       gst = Value(gst),
       stockValue = Value(stockValue);
  static Insertable<DebitNoteLineRow> custom({
    Expression<int>? id,
    Expression<int>? noteId,
    Expression<int>? billLineId,
    Expression<int>? itemId,
    Expression<String>? qty,
    Expression<String>? stockQty,
    Expression<String>? taxable,
    Expression<String>? gst,
    Expression<String>? stockValue,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (noteId != null) 'note_id': noteId,
      if (billLineId != null) 'bill_line_id': billLineId,
      if (itemId != null) 'item_id': itemId,
      if (qty != null) 'qty': qty,
      if (stockQty != null) 'stock_qty': stockQty,
      if (taxable != null) 'taxable': taxable,
      if (gst != null) 'gst': gst,
      if (stockValue != null) 'stock_value': stockValue,
    });
  }

  DebitNoteLinesCompanion copyWith({
    Value<int>? id,
    Value<int>? noteId,
    Value<int>? billLineId,
    Value<int>? itemId,
    Value<Rational>? qty,
    Value<Rational>? stockQty,
    Value<Rational>? taxable,
    Value<Rational>? gst,
    Value<Rational>? stockValue,
  }) {
    return DebitNoteLinesCompanion(
      id: id ?? this.id,
      noteId: noteId ?? this.noteId,
      billLineId: billLineId ?? this.billLineId,
      itemId: itemId ?? this.itemId,
      qty: qty ?? this.qty,
      stockQty: stockQty ?? this.stockQty,
      taxable: taxable ?? this.taxable,
      gst: gst ?? this.gst,
      stockValue: stockValue ?? this.stockValue,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (noteId.present) {
      map['note_id'] = Variable<int>(noteId.value);
    }
    if (billLineId.present) {
      map['bill_line_id'] = Variable<int>(billLineId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (qty.present) {
      map['qty'] = Variable<String>($DebitNoteLinesTable.$converterqty.toSql(qty.value));
    }
    if (stockQty.present) {
      map['stock_qty'] = Variable<String>($DebitNoteLinesTable.$converterstockQty.toSql(stockQty.value));
    }
    if (taxable.present) {
      map['taxable'] = Variable<String>($DebitNoteLinesTable.$convertertaxable.toSql(taxable.value));
    }
    if (gst.present) {
      map['gst'] = Variable<String>($DebitNoteLinesTable.$convertergst.toSql(gst.value));
    }
    if (stockValue.present) {
      map['stock_value'] = Variable<String>($DebitNoteLinesTable.$converterstockValue.toSql(stockValue.value));
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DebitNoteLinesCompanion(')
          ..write('id: $id, ')
          ..write('noteId: $noteId, ')
          ..write('billLineId: $billLineId, ')
          ..write('itemId: $itemId, ')
          ..write('qty: $qty, ')
          ..write('stockQty: $stockQty, ')
          ..write('taxable: $taxable, ')
          ..write('gst: $gst, ')
          ..write('stockValue: $stockValue')
          ..write(')'))
        .toString();
  }
}

class $SupplierPaymentsTable extends SupplierPayments with TableInfo<$SupplierPaymentsTable, SupplierPaymentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SupplierPaymentsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<DateTime> date = GeneratedColumn<DateTime>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _supplierIdMeta = const VerificationMeta('supplierId');
  @override
  late final GeneratedColumn<int> supplierId = GeneratedColumn<int>(
    'supplier_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES suppliers (id)'),
  );
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<int> billId = GeneratedColumn<int>(
    'bill_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES purchase_bills (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> amount = GeneratedColumn<String>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($SupplierPaymentsTable.$converteramount);
  @override
  late final GeneratedColumnWithTypeConverter<PayMode, String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<PayMode>($SupplierPaymentsTable.$convertermode);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _cancelledMeta = const VerificationMeta('cancelled');
  @override
  late final GeneratedColumn<bool> cancelled = GeneratedColumn<bool>(
    'cancelled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("cancelled" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, date, supplierId, billId, amount, mode, note, cancelled];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'supplier_payments';
  @override
  VerificationContext validateIntegrity(Insertable<SupplierPaymentRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date')) {
      context.handle(_dateMeta, date.isAcceptableOrUnknown(data['date']!, _dateMeta));
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('supplier_id')) {
      context.handle(_supplierIdMeta, supplierId.isAcceptableOrUnknown(data['supplier_id']!, _supplierIdMeta));
    }
    if (data.containsKey('bill_id')) {
      context.handle(_billIdMeta, billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta));
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('cancelled')) {
      context.handle(_cancelledMeta, cancelled.isAcceptableOrUnknown(data['cancelled']!, _cancelledMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SupplierPaymentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SupplierPaymentRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      date: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}date'])!,
      supplierId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}supplier_id']),
      billId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}bill_id']),
      amount: $SupplierPaymentsTable.$converteramount.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}amount'])!,
      ),
      mode: $SupplierPaymentsTable.$convertermode.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mode'])!,
      ),
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note'])!,
      cancelled: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}cancelled'])!,
    );
  }

  @override
  $SupplierPaymentsTable createAlias(String alias) {
    return $SupplierPaymentsTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converteramount = _r;
  static JsonTypeConverter2<PayMode, String, String> $convertermode = const EnumNameConverter<PayMode>(PayMode.values);
}

class SupplierPaymentRow extends DataClass implements Insertable<SupplierPaymentRow> {
  final int id;
  final DateTime date;
  final int? supplierId;
  final int? billId;
  final Rational amount;
  final PayMode mode;
  final String note;
  final bool cancelled;
  const SupplierPaymentRow({
    required this.id,
    required this.date,
    this.supplierId,
    this.billId,
    required this.amount,
    required this.mode,
    required this.note,
    required this.cancelled,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['date'] = Variable<DateTime>(date);
    if (!nullToAbsent || supplierId != null) {
      map['supplier_id'] = Variable<int>(supplierId);
    }
    if (!nullToAbsent || billId != null) {
      map['bill_id'] = Variable<int>(billId);
    }
    {
      map['amount'] = Variable<String>($SupplierPaymentsTable.$converteramount.toSql(amount));
    }
    {
      map['mode'] = Variable<String>($SupplierPaymentsTable.$convertermode.toSql(mode));
    }
    map['note'] = Variable<String>(note);
    map['cancelled'] = Variable<bool>(cancelled);
    return map;
  }

  SupplierPaymentsCompanion toCompanion(bool nullToAbsent) {
    return SupplierPaymentsCompanion(
      id: Value(id),
      date: Value(date),
      supplierId: supplierId == null && nullToAbsent ? const Value.absent() : Value(supplierId),
      billId: billId == null && nullToAbsent ? const Value.absent() : Value(billId),
      amount: Value(amount),
      mode: Value(mode),
      note: Value(note),
      cancelled: Value(cancelled),
    );
  }

  factory SupplierPaymentRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SupplierPaymentRow(
      id: serializer.fromJson<int>(json['id']),
      date: serializer.fromJson<DateTime>(json['date']),
      supplierId: serializer.fromJson<int?>(json['supplierId']),
      billId: serializer.fromJson<int?>(json['billId']),
      amount: serializer.fromJson<Rational>(json['amount']),
      mode: $SupplierPaymentsTable.$convertermode.fromJson(serializer.fromJson<String>(json['mode'])),
      note: serializer.fromJson<String>(json['note']),
      cancelled: serializer.fromJson<bool>(json['cancelled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'date': serializer.toJson<DateTime>(date),
      'supplierId': serializer.toJson<int?>(supplierId),
      'billId': serializer.toJson<int?>(billId),
      'amount': serializer.toJson<Rational>(amount),
      'mode': serializer.toJson<String>($SupplierPaymentsTable.$convertermode.toJson(mode)),
      'note': serializer.toJson<String>(note),
      'cancelled': serializer.toJson<bool>(cancelled),
    };
  }

  SupplierPaymentRow copyWith({
    int? id,
    DateTime? date,
    Value<int?> supplierId = const Value.absent(),
    Value<int?> billId = const Value.absent(),
    Rational? amount,
    PayMode? mode,
    String? note,
    bool? cancelled,
  }) => SupplierPaymentRow(
    id: id ?? this.id,
    date: date ?? this.date,
    supplierId: supplierId.present ? supplierId.value : this.supplierId,
    billId: billId.present ? billId.value : this.billId,
    amount: amount ?? this.amount,
    mode: mode ?? this.mode,
    note: note ?? this.note,
    cancelled: cancelled ?? this.cancelled,
  );
  SupplierPaymentRow copyWithCompanion(SupplierPaymentsCompanion data) {
    return SupplierPaymentRow(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      supplierId: data.supplierId.present ? data.supplierId.value : this.supplierId,
      billId: data.billId.present ? data.billId.value : this.billId,
      amount: data.amount.present ? data.amount.value : this.amount,
      mode: data.mode.present ? data.mode.value : this.mode,
      note: data.note.present ? data.note.value : this.note,
      cancelled: data.cancelled.present ? data.cancelled.value : this.cancelled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SupplierPaymentRow(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('supplierId: $supplierId, ')
          ..write('billId: $billId, ')
          ..write('amount: $amount, ')
          ..write('mode: $mode, ')
          ..write('note: $note, ')
          ..write('cancelled: $cancelled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, date, supplierId, billId, amount, mode, note, cancelled);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SupplierPaymentRow &&
          other.id == this.id &&
          other.date == this.date &&
          other.supplierId == this.supplierId &&
          other.billId == this.billId &&
          other.amount == this.amount &&
          other.mode == this.mode &&
          other.note == this.note &&
          other.cancelled == this.cancelled);
}

class SupplierPaymentsCompanion extends UpdateCompanion<SupplierPaymentRow> {
  final Value<int> id;
  final Value<DateTime> date;
  final Value<int?> supplierId;
  final Value<int?> billId;
  final Value<Rational> amount;
  final Value<PayMode> mode;
  final Value<String> note;
  final Value<bool> cancelled;
  const SupplierPaymentsCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.supplierId = const Value.absent(),
    this.billId = const Value.absent(),
    this.amount = const Value.absent(),
    this.mode = const Value.absent(),
    this.note = const Value.absent(),
    this.cancelled = const Value.absent(),
  });
  SupplierPaymentsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime date,
    this.supplierId = const Value.absent(),
    this.billId = const Value.absent(),
    required Rational amount,
    required PayMode mode,
    this.note = const Value.absent(),
    this.cancelled = const Value.absent(),
  }) : date = Value(date),
       amount = Value(amount),
       mode = Value(mode);
  static Insertable<SupplierPaymentRow> custom({
    Expression<int>? id,
    Expression<DateTime>? date,
    Expression<int>? supplierId,
    Expression<int>? billId,
    Expression<String>? amount,
    Expression<String>? mode,
    Expression<String>? note,
    Expression<bool>? cancelled,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (supplierId != null) 'supplier_id': supplierId,
      if (billId != null) 'bill_id': billId,
      if (amount != null) 'amount': amount,
      if (mode != null) 'mode': mode,
      if (note != null) 'note': note,
      if (cancelled != null) 'cancelled': cancelled,
    });
  }

  SupplierPaymentsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? date,
    Value<int?>? supplierId,
    Value<int?>? billId,
    Value<Rational>? amount,
    Value<PayMode>? mode,
    Value<String>? note,
    Value<bool>? cancelled,
  }) {
    return SupplierPaymentsCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      supplierId: supplierId ?? this.supplierId,
      billId: billId ?? this.billId,
      amount: amount ?? this.amount,
      mode: mode ?? this.mode,
      note: note ?? this.note,
      cancelled: cancelled ?? this.cancelled,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<DateTime>(date.value);
    }
    if (supplierId.present) {
      map['supplier_id'] = Variable<int>(supplierId.value);
    }
    if (billId.present) {
      map['bill_id'] = Variable<int>(billId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>($SupplierPaymentsTable.$converteramount.toSql(amount.value));
    }
    if (mode.present) {
      map['mode'] = Variable<String>($SupplierPaymentsTable.$convertermode.toSql(mode.value));
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (cancelled.present) {
      map['cancelled'] = Variable<bool>(cancelled.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SupplierPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('supplierId: $supplierId, ')
          ..write('billId: $billId, ')
          ..write('amount: $amount, ')
          ..write('mode: $mode, ')
          ..write('note: $note, ')
          ..write('cancelled: $cancelled')
          ..write(')'))
        .toString();
  }
}

class $RevisionsTable extends Revisions with TableInfo<$RevisionsTable, RevisionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RevisionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _docIdMeta = const VerificationMeta('docId');
  @override
  late final GeneratedColumn<int> docId = GeneratedColumn<int>(
    'doc_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> oldTotal = GeneratedColumn<String>(
    'old_total',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($RevisionsTable.$converteroldTotal);
  @override
  late final GeneratedColumnWithTypeConverter<Rational, String> newTotal = GeneratedColumn<String>(
    'new_total',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Rational>($RevisionsTable.$converternewTotal);
  static const VerificationMeta _snapshotMeta = const VerificationMeta('snapshot');
  @override
  late final GeneratedColumn<String> snapshot = GeneratedColumn<String>(
    'snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, kind, docId, at, reason, oldTotal, newTotal, snapshot];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'revisions';
  @override
  VerificationContext validateIntegrity(Insertable<RevisionRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('doc_id')) {
      context.handle(_docIdMeta, docId.isAcceptableOrUnknown(data['doc_id']!, _docIdMeta));
    } else if (isInserting) {
      context.missing(_docIdMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta, reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    }
    if (data.containsKey('snapshot')) {
      context.handle(_snapshotMeta, snapshot.isAcceptableOrUnknown(data['snapshot']!, _snapshotMeta));
    } else if (isInserting) {
      context.missing(_snapshotMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RevisionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RevisionRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      docId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}doc_id'])!,
      at: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}at'])!,
      reason: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reason'])!,
      oldTotal: $RevisionsTable.$converteroldTotal.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}old_total'])!,
      ),
      newTotal: $RevisionsTable.$converternewTotal.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}new_total'])!,
      ),
      snapshot: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}snapshot'])!,
    );
  }

  @override
  $RevisionsTable createAlias(String alias) {
    return $RevisionsTable(attachedDatabase, alias);
  }

  static TypeConverter<Rational, String> $converteroldTotal = _r;
  static TypeConverter<Rational, String> $converternewTotal = _r;
}

class RevisionRow extends DataClass implements Insertable<RevisionRow> {
  final int id;
  final String kind;
  final int docId;
  final DateTime at;
  final String reason;
  final Rational oldTotal;
  final Rational newTotal;

  /// JSON of the bill as it was before this edit (lines, payments).
  final String snapshot;
  const RevisionRow({
    required this.id,
    required this.kind,
    required this.docId,
    required this.at,
    required this.reason,
    required this.oldTotal,
    required this.newTotal,
    required this.snapshot,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['doc_id'] = Variable<int>(docId);
    map['at'] = Variable<DateTime>(at);
    map['reason'] = Variable<String>(reason);
    {
      map['old_total'] = Variable<String>($RevisionsTable.$converteroldTotal.toSql(oldTotal));
    }
    {
      map['new_total'] = Variable<String>($RevisionsTable.$converternewTotal.toSql(newTotal));
    }
    map['snapshot'] = Variable<String>(snapshot);
    return map;
  }

  RevisionsCompanion toCompanion(bool nullToAbsent) {
    return RevisionsCompanion(
      id: Value(id),
      kind: Value(kind),
      docId: Value(docId),
      at: Value(at),
      reason: Value(reason),
      oldTotal: Value(oldTotal),
      newTotal: Value(newTotal),
      snapshot: Value(snapshot),
    );
  }

  factory RevisionRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RevisionRow(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      docId: serializer.fromJson<int>(json['docId']),
      at: serializer.fromJson<DateTime>(json['at']),
      reason: serializer.fromJson<String>(json['reason']),
      oldTotal: serializer.fromJson<Rational>(json['oldTotal']),
      newTotal: serializer.fromJson<Rational>(json['newTotal']),
      snapshot: serializer.fromJson<String>(json['snapshot']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'docId': serializer.toJson<int>(docId),
      'at': serializer.toJson<DateTime>(at),
      'reason': serializer.toJson<String>(reason),
      'oldTotal': serializer.toJson<Rational>(oldTotal),
      'newTotal': serializer.toJson<Rational>(newTotal),
      'snapshot': serializer.toJson<String>(snapshot),
    };
  }

  RevisionRow copyWith({
    int? id,
    String? kind,
    int? docId,
    DateTime? at,
    String? reason,
    Rational? oldTotal,
    Rational? newTotal,
    String? snapshot,
  }) => RevisionRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    docId: docId ?? this.docId,
    at: at ?? this.at,
    reason: reason ?? this.reason,
    oldTotal: oldTotal ?? this.oldTotal,
    newTotal: newTotal ?? this.newTotal,
    snapshot: snapshot ?? this.snapshot,
  );
  RevisionRow copyWithCompanion(RevisionsCompanion data) {
    return RevisionRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      docId: data.docId.present ? data.docId.value : this.docId,
      at: data.at.present ? data.at.value : this.at,
      reason: data.reason.present ? data.reason.value : this.reason,
      oldTotal: data.oldTotal.present ? data.oldTotal.value : this.oldTotal,
      newTotal: data.newTotal.present ? data.newTotal.value : this.newTotal,
      snapshot: data.snapshot.present ? data.snapshot.value : this.snapshot,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RevisionRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('docId: $docId, ')
          ..write('at: $at, ')
          ..write('reason: $reason, ')
          ..write('oldTotal: $oldTotal, ')
          ..write('newTotal: $newTotal, ')
          ..write('snapshot: $snapshot')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, docId, at, reason, oldTotal, newTotal, snapshot);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RevisionRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.docId == this.docId &&
          other.at == this.at &&
          other.reason == this.reason &&
          other.oldTotal == this.oldTotal &&
          other.newTotal == this.newTotal &&
          other.snapshot == this.snapshot);
}

class RevisionsCompanion extends UpdateCompanion<RevisionRow> {
  final Value<int> id;
  final Value<String> kind;
  final Value<int> docId;
  final Value<DateTime> at;
  final Value<String> reason;
  final Value<Rational> oldTotal;
  final Value<Rational> newTotal;
  final Value<String> snapshot;
  const RevisionsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.docId = const Value.absent(),
    this.at = const Value.absent(),
    this.reason = const Value.absent(),
    this.oldTotal = const Value.absent(),
    this.newTotal = const Value.absent(),
    this.snapshot = const Value.absent(),
  });
  RevisionsCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    required int docId,
    required DateTime at,
    this.reason = const Value.absent(),
    required Rational oldTotal,
    required Rational newTotal,
    required String snapshot,
  }) : kind = Value(kind),
       docId = Value(docId),
       at = Value(at),
       oldTotal = Value(oldTotal),
       newTotal = Value(newTotal),
       snapshot = Value(snapshot);
  static Insertable<RevisionRow> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<int>? docId,
    Expression<DateTime>? at,
    Expression<String>? reason,
    Expression<String>? oldTotal,
    Expression<String>? newTotal,
    Expression<String>? snapshot,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (docId != null) 'doc_id': docId,
      if (at != null) 'at': at,
      if (reason != null) 'reason': reason,
      if (oldTotal != null) 'old_total': oldTotal,
      if (newTotal != null) 'new_total': newTotal,
      if (snapshot != null) 'snapshot': snapshot,
    });
  }

  RevisionsCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<int>? docId,
    Value<DateTime>? at,
    Value<String>? reason,
    Value<Rational>? oldTotal,
    Value<Rational>? newTotal,
    Value<String>? snapshot,
  }) {
    return RevisionsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      docId: docId ?? this.docId,
      at: at ?? this.at,
      reason: reason ?? this.reason,
      oldTotal: oldTotal ?? this.oldTotal,
      newTotal: newTotal ?? this.newTotal,
      snapshot: snapshot ?? this.snapshot,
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
    if (docId.present) {
      map['doc_id'] = Variable<int>(docId.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (oldTotal.present) {
      map['old_total'] = Variable<String>($RevisionsTable.$converteroldTotal.toSql(oldTotal.value));
    }
    if (newTotal.present) {
      map['new_total'] = Variable<String>($RevisionsTable.$converternewTotal.toSql(newTotal.value));
    }
    if (snapshot.present) {
      map['snapshot'] = Variable<String>(snapshot.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RevisionsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('docId: $docId, ')
          ..write('at: $at, ')
          ..write('reason: $reason, ')
          ..write('oldTotal: $oldTotal, ')
          ..write('newTotal: $newTotal, ')
          ..write('snapshot: $snapshot')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $BusinessesTable businesses = $BusinessesTable(this);
  late final $ItemsTable items = $ItemsTable(this);
  late final $ItemConversionsTable itemConversions = $ItemConversionsTable(this);
  late final $SuppliersTable suppliers = $SuppliersTable(this);
  late final $FormulasTable formulas = $FormulasTable(this);
  late final $FormulaLinesTable formulaLines = $FormulaLinesTable(this);
  late final $FormulaDirectCostsTable formulaDirectCosts = $FormulaDirectCostsTable(this);
  late final $PurchaseBillsTable purchaseBills = $PurchaseBillsTable(this);
  late final $PurchaseBillLinesTable purchaseBillLines = $PurchaseBillLinesTable(this);
  late final $PurchaseChargesTable purchaseCharges = $PurchaseChargesTable(this);
  late final $LotsTable lots = $LotsTable(this);
  late final $StockMovementsTable stockMovements = $StockMovementsTable(this);
  late final $ProductionRunsTable productionRuns = $ProductionRunsTable(this);
  late final $ProductionRunLinesTable productionRunLines = $ProductionRunLinesTable(this);
  late final $CustomersTable customers = $CustomersTable(this);
  late final $SalesTable sales = $SalesTable(this);
  late final $SaleLinesTable saleLines = $SaleLinesTable(this);
  late final $PaymentsTable payments = $PaymentsTable(this);
  late final $ExpensesTable expenses = $ExpensesTable(this);
  late final $SalesChannelsTable salesChannels = $SalesChannelsTable(this);
  late final $CreditNotesTable creditNotes = $CreditNotesTable(this);
  late final $CreditNoteLinesTable creditNoteLines = $CreditNoteLinesTable(this);
  late final $DebitNotesTable debitNotes = $DebitNotesTable(this);
  late final $DebitNoteLinesTable debitNoteLines = $DebitNoteLinesTable(this);
  late final $SupplierPaymentsTable supplierPayments = $SupplierPaymentsTable(this);
  late final $RevisionsTable revisions = $RevisionsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    businesses,
    items,
    itemConversions,
    suppliers,
    formulas,
    formulaLines,
    formulaDirectCosts,
    purchaseBills,
    purchaseBillLines,
    purchaseCharges,
    lots,
    stockMovements,
    productionRuns,
    productionRunLines,
    customers,
    sales,
    saleLines,
    payments,
    expenses,
    salesChannels,
    creditNotes,
    creditNoteLines,
    debitNotes,
    debitNoteLines,
    supplierPayments,
    revisions,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('items', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('item_conversions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('items', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('formulas', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('formulas', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('formula_lines', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('formulas', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('formula_direct_costs', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$BusinessesTableCreateCompanionBuilder = BusinessesCompanion Function({
  Value<int> id,
  required String name,
  required BusinessType type,
  required GstScheme gstScheme,
  required String stateCode,
  Value<String?> gstin,
  required String packId,
  Value<DateTime> createdAt,
  Value<String> address,
  Value<String> phone,
  Value<String> email,
  Value<String> upiId,
  Value<String> invoiceNote,
  Value<String> tallyLedgers,
});
typedef $$BusinessesTableUpdateCompanionBuilder = BusinessesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<BusinessType> type,
  Value<GstScheme> gstScheme,
  Value<String> stateCode,
  Value<String?> gstin,
  Value<String> packId,
  Value<DateTime> createdAt,
  Value<String> address,
  Value<String> phone,
  Value<String> email,
  Value<String> upiId,
  Value<String> invoiceNote,
  Value<String> tallyLedgers,
});

class $$BusinessesTableFilterComposer extends Composer<_$AppDatabase, $BusinessesTable> {
  $$BusinessesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<BusinessType, BusinessType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<GstScheme, GstScheme, String> get gstScheme =>
      $composableBuilder(column: $table.gstScheme, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get stateCode =>
      $composableBuilder(column: $table.stateCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gstin =>
      $composableBuilder(column: $table.gstin, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get packId =>
      $composableBuilder(column: $table.packId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get upiId =>
      $composableBuilder(column: $table.upiId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get invoiceNote =>
      $composableBuilder(column: $table.invoiceNote, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tallyLedgers =>
      $composableBuilder(column: $table.tallyLedgers, builder: (column) => ColumnFilters(column));
}

class $$BusinessesTableOrderingComposer extends Composer<_$AppDatabase, $BusinessesTable> {
  $$BusinessesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gstScheme =>
      $composableBuilder(column: $table.gstScheme, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stateCode =>
      $composableBuilder(column: $table.stateCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gstin =>
      $composableBuilder(column: $table.gstin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get packId =>
      $composableBuilder(column: $table.packId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get upiId =>
      $composableBuilder(column: $table.upiId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get invoiceNote =>
      $composableBuilder(column: $table.invoiceNote, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tallyLedgers =>
      $composableBuilder(column: $table.tallyLedgers, builder: (column) => ColumnOrderings(column));
}

class $$BusinessesTableAnnotationComposer extends Composer<_$AppDatabase, $BusinessesTable> {
  $$BusinessesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BusinessType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumnWithTypeConverter<GstScheme, String> get gstScheme =>
      $composableBuilder(column: $table.gstScheme, builder: (column) => column);

  GeneratedColumn<String> get stateCode => $composableBuilder(column: $table.stateCode, builder: (column) => column);

  GeneratedColumn<String> get gstin => $composableBuilder(column: $table.gstin, builder: (column) => column);

  GeneratedColumn<String> get packId => $composableBuilder(column: $table.packId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get address => $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get phone => $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get email => $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get upiId => $composableBuilder(column: $table.upiId, builder: (column) => column);

  GeneratedColumn<String> get invoiceNote =>
      $composableBuilder(column: $table.invoiceNote, builder: (column) => column);

  GeneratedColumn<String> get tallyLedgers =>
      $composableBuilder(column: $table.tallyLedgers, builder: (column) => column);
}

class $$BusinessesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BusinessesTable,
          BusinessRow,
          $$BusinessesTableFilterComposer,
          $$BusinessesTableOrderingComposer,
          $$BusinessesTableAnnotationComposer,
          $$BusinessesTableCreateCompanionBuilder,
          $$BusinessesTableUpdateCompanionBuilder,
          (BusinessRow, BaseReferences<_$AppDatabase, $BusinessesTable, BusinessRow>),
          BusinessRow,
          PrefetchHooks Function()
        > {
  $$BusinessesTableTableManager(_$AppDatabase db, $BusinessesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BusinessesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BusinessesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BusinessesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<BusinessType> type = const Value.absent(),
                Value<GstScheme> gstScheme = const Value.absent(),
                Value<String> stateCode = const Value.absent(),
                Value<String?> gstin = const Value.absent(),
                Value<String> packId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String> upiId = const Value.absent(),
                Value<String> invoiceNote = const Value.absent(),
                Value<String> tallyLedgers = const Value.absent(),
              }) => BusinessesCompanion(
                id: id,
                name: name,
                type: type,
                gstScheme: gstScheme,
                stateCode: stateCode,
                gstin: gstin,
                packId: packId,
                createdAt: createdAt,
                address: address,
                phone: phone,
                email: email,
                upiId: upiId,
                invoiceNote: invoiceNote,
                tallyLedgers: tallyLedgers,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required BusinessType type,
                required GstScheme gstScheme,
                required String stateCode,
                Value<String?> gstin = const Value.absent(),
                required String packId,
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String> upiId = const Value.absent(),
                Value<String> invoiceNote = const Value.absent(),
                Value<String> tallyLedgers = const Value.absent(),
              }) => BusinessesCompanion.insert(
                id: id,
                name: name,
                type: type,
                gstScheme: gstScheme,
                stateCode: stateCode,
                gstin: gstin,
                packId: packId,
                createdAt: createdAt,
                address: address,
                phone: phone,
                email: email,
                upiId: upiId,
                invoiceNote: invoiceNote,
                tallyLedgers: tallyLedgers,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BusinessesTable, BusinessRow>(table),
                  BaseReferences<_$AppDatabase, $BusinessesTable, BusinessRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BusinessesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BusinessesTable,
      BusinessRow,
      $$BusinessesTableFilterComposer,
      $$BusinessesTableOrderingComposer,
      $$BusinessesTableAnnotationComposer,
      $$BusinessesTableCreateCompanionBuilder,
      $$BusinessesTableUpdateCompanionBuilder,
      (BusinessRow, BaseReferences<_$AppDatabase, $BusinessesTable, BusinessRow>),
      BusinessRow,
      PrefetchHooks Function()
    >;
typedef $$ItemsTableCreateCompanionBuilder = ItemsCompanion Function({
  Value<int> id,
  required String name,
  required ItemKind kind,
  Value<String> category,
  required String stockUnit,
  required Tracking tracking,
  Value<bool> expiryTracked,
  Value<int?> shelfLifeDays,
  Value<bool> warrantyTracked,
  Value<int?> warrantyMonths,
  required Rational gstRate,
  Value<String> hsn,
  Value<Rational?> standardCost,
  Value<Rational?> salePrice,
  Value<bool> archived,
  Value<Rational?> minStock,
});
typedef $$ItemsTableUpdateCompanionBuilder = ItemsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<ItemKind> kind,
  Value<String> category,
  Value<String> stockUnit,
  Value<Tracking> tracking,
  Value<bool> expiryTracked,
  Value<int?> shelfLifeDays,
  Value<bool> warrantyTracked,
  Value<int?> warrantyMonths,
  Value<Rational> gstRate,
  Value<String> hsn,
  Value<Rational?> standardCost,
  Value<Rational?> salePrice,
  Value<bool> archived,
  Value<Rational?> minStock,
});

final class $$ItemsTableReferences extends BaseReferences<_$AppDatabase, $ItemsTable, ItemRow> {
  $$ItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ItemConversionsTable, List<ConversionRow>> _itemConversionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.itemConversions, aliasName: 'items__id__item_conversions__item_id');

  $$ItemConversionsTableProcessedTableManager get itemConversionsRefs {
    final manager = $$ItemConversionsTableTableManager(
      $_db,
      $_db.itemConversions,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_itemConversionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$FormulasTable, List<FormulaRow>> _formulasRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.formulas, aliasName: 'items__id__formulas__output_item_id');

  $$FormulasTableProcessedTableManager get formulasRefs {
    final manager = $$FormulasTableTableManager(
      $_db,
      $_db.formulas,
    ).filter((f) => f.outputItemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_formulasRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$FormulaLinesTable, List<FormulaLineRow>> _formulaLinesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.formulaLines, aliasName: 'items__id__formula_lines__item_id');

  $$FormulaLinesTableProcessedTableManager get formulaLinesRefs {
    final manager = $$FormulaLinesTableTableManager(
      $_db,
      $_db.formulaLines,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_formulaLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PurchaseBillLinesTable, List<PurchaseLineRow>> _purchaseBillLinesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.purchaseBillLines, aliasName: 'items__id__purchase_bill_lines__item_id');

  $$PurchaseBillLinesTableProcessedTableManager get purchaseBillLinesRefs {
    final manager = $$PurchaseBillLinesTableTableManager(
      $_db,
      $_db.purchaseBillLines,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_purchaseBillLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$LotsTable, List<LotRow>> _lotsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.lots, aliasName: 'items__id__lots__item_id');

  $$LotsTableProcessedTableManager get lotsRefs {
    final manager = $$LotsTableTableManager(
      $_db,
      $_db.lots,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_lotsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$StockMovementsTable, List<MovementRow>> _stockMovementsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.stockMovements, aliasName: 'items__id__stock_movements__item_id');

  $$StockMovementsTableProcessedTableManager get stockMovementsRefs {
    final manager = $$StockMovementsTableTableManager(
      $_db,
      $_db.stockMovements,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_stockMovementsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ProductionRunsTable, List<RunRow>> _productionRunsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.productionRuns, aliasName: 'items__id__production_runs__output_item_id');

  $$ProductionRunsTableProcessedTableManager get productionRunsRefs {
    final manager = $$ProductionRunsTableTableManager(
      $_db,
      $_db.productionRuns,
    ).filter((f) => f.outputItemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_productionRunsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ProductionRunLinesTable, List<RunLineRow>> _productionRunLinesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.productionRunLines, aliasName: 'items__id__production_run_lines__item_id');

  $$ProductionRunLinesTableProcessedTableManager get productionRunLinesRefs {
    final manager = $$ProductionRunLinesTableTableManager(
      $_db,
      $_db.productionRunLines,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_productionRunLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$SaleLinesTable, List<SaleLineRow>> _saleLinesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.saleLines, aliasName: 'items__id__sale_lines__item_id');

  $$SaleLinesTableProcessedTableManager get saleLinesRefs {
    final manager = $$SaleLinesTableTableManager(
      $_db,
      $_db.saleLines,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_saleLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$CreditNoteLinesTable, List<CreditNoteLineRow>> _creditNoteLinesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.creditNoteLines, aliasName: 'items__id__credit_note_lines__item_id');

  $$CreditNoteLinesTableProcessedTableManager get creditNoteLinesRefs {
    final manager = $$CreditNoteLinesTableTableManager(
      $_db,
      $_db.creditNoteLines,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_creditNoteLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$DebitNoteLinesTable, List<DebitNoteLineRow>> _debitNoteLinesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.debitNoteLines, aliasName: 'items__id__debit_note_lines__item_id');

  $$DebitNoteLinesTableProcessedTableManager get debitNoteLinesRefs {
    final manager = $$DebitNoteLinesTableTableManager(
      $_db,
      $_db.debitNoteLines,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_debitNoteLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ItemsTableFilterComposer extends Composer<_$AppDatabase, $ItemsTable> {
  $$ItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<ItemKind, ItemKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get stockUnit =>
      $composableBuilder(column: $table.stockUnit, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Tracking, Tracking, String> get tracking =>
      $composableBuilder(column: $table.tracking, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get expiryTracked =>
      $composableBuilder(column: $table.expiryTracked, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get shelfLifeDays =>
      $composableBuilder(column: $table.shelfLifeDays, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get warrantyTracked =>
      $composableBuilder(column: $table.warrantyTracked, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get warrantyMonths =>
      $composableBuilder(column: $table.warrantyMonths, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get gstRate =>
      $composableBuilder(column: $table.gstRate, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get hsn => $composableBuilder(column: $table.hsn, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational?, Rational, String> get standardCost =>
      $composableBuilder(column: $table.standardCost, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational?, Rational, String> get salePrice =>
      $composableBuilder(column: $table.salePrice, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational?, Rational, String> get minStock =>
      $composableBuilder(column: $table.minStock, builder: (column) => ColumnWithTypeConverterFilters(column));

  Expression<bool> itemConversionsRefs(Expression<bool> Function($$ItemConversionsTableFilterComposer f) f) {
    final $$ItemConversionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemConversions,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemConversionsTableFilterComposer(
            $db: $db,
            $table: $db.itemConversions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> formulasRefs(Expression<bool> Function($$FormulasTableFilterComposer f) f) {
    final $$FormulasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.formulas,
      getReferencedColumn: (t) => t.outputItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulasTableFilterComposer(
            $db: $db,
            $table: $db.formulas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> formulaLinesRefs(Expression<bool> Function($$FormulaLinesTableFilterComposer f) f) {
    final $$FormulaLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.formulaLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulaLinesTableFilterComposer(
            $db: $db,
            $table: $db.formulaLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> purchaseBillLinesRefs(Expression<bool> Function($$PurchaseBillLinesTableFilterComposer f) f) {
    final $$PurchaseBillLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.purchaseBillLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillLinesTableFilterComposer(
            $db: $db,
            $table: $db.purchaseBillLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> lotsRefs(Expression<bool> Function($$LotsTableFilterComposer f) f) {
    final $$LotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.lots,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LotsTableFilterComposer(
            $db: $db,
            $table: $db.lots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> stockMovementsRefs(Expression<bool> Function($$StockMovementsTableFilterComposer f) f) {
    final $$StockMovementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stockMovements,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$StockMovementsTableFilterComposer(
            $db: $db,
            $table: $db.stockMovements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> productionRunsRefs(Expression<bool> Function($$ProductionRunsTableFilterComposer f) f) {
    final $$ProductionRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productionRuns,
      getReferencedColumn: (t) => t.outputItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProductionRunsTableFilterComposer(
            $db: $db,
            $table: $db.productionRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> productionRunLinesRefs(Expression<bool> Function($$ProductionRunLinesTableFilterComposer f) f) {
    final $$ProductionRunLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productionRunLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProductionRunLinesTableFilterComposer(
            $db: $db,
            $table: $db.productionRunLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> saleLinesRefs(Expression<bool> Function($$SaleLinesTableFilterComposer f) f) {
    final $$SaleLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.saleLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SaleLinesTableFilterComposer(
            $db: $db,
            $table: $db.saleLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> creditNoteLinesRefs(Expression<bool> Function($$CreditNoteLinesTableFilterComposer f) f) {
    final $$CreditNoteLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.creditNoteLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNoteLinesTableFilterComposer(
            $db: $db,
            $table: $db.creditNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> debitNoteLinesRefs(Expression<bool> Function($$DebitNoteLinesTableFilterComposer f) f) {
    final $$DebitNoteLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitNoteLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNoteLinesTableFilterComposer(
            $db: $db,
            $table: $db.debitNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ItemsTableOrderingComposer extends Composer<_$AppDatabase, $ItemsTable> {
  $$ItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stockUnit =>
      $composableBuilder(column: $table.stockUnit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tracking =>
      $composableBuilder(column: $table.tracking, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get expiryTracked =>
      $composableBuilder(column: $table.expiryTracked, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get shelfLifeDays =>
      $composableBuilder(column: $table.shelfLifeDays, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get warrantyTracked =>
      $composableBuilder(column: $table.warrantyTracked, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get warrantyMonths =>
      $composableBuilder(column: $table.warrantyMonths, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gstRate =>
      $composableBuilder(column: $table.gstRate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get hsn =>
      $composableBuilder(column: $table.hsn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get standardCost =>
      $composableBuilder(column: $table.standardCost, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get salePrice =>
      $composableBuilder(column: $table.salePrice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get minStock =>
      $composableBuilder(column: $table.minStock, builder: (column) => ColumnOrderings(column));
}

class $$ItemsTableAnnotationComposer extends Composer<_$AppDatabase, $ItemsTable> {
  $$ItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ItemKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get category => $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get stockUnit => $composableBuilder(column: $table.stockUnit, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Tracking, String> get tracking =>
      $composableBuilder(column: $table.tracking, builder: (column) => column);

  GeneratedColumn<bool> get expiryTracked =>
      $composableBuilder(column: $table.expiryTracked, builder: (column) => column);

  GeneratedColumn<int> get shelfLifeDays =>
      $composableBuilder(column: $table.shelfLifeDays, builder: (column) => column);

  GeneratedColumn<bool> get warrantyTracked =>
      $composableBuilder(column: $table.warrantyTracked, builder: (column) => column);

  GeneratedColumn<int> get warrantyMonths =>
      $composableBuilder(column: $table.warrantyMonths, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get gstRate =>
      $composableBuilder(column: $table.gstRate, builder: (column) => column);

  GeneratedColumn<String> get hsn => $composableBuilder(column: $table.hsn, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational?, String> get standardCost =>
      $composableBuilder(column: $table.standardCost, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational?, String> get salePrice =>
      $composableBuilder(column: $table.salePrice, builder: (column) => column);

  GeneratedColumn<bool> get archived => $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational?, String> get minStock =>
      $composableBuilder(column: $table.minStock, builder: (column) => column);

  Expression<T> itemConversionsRefs<T extends Object>(
    Expression<T> Function($$ItemConversionsTableAnnotationComposer a) f,
  ) {
    final $$ItemConversionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.itemConversions,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemConversionsTableAnnotationComposer(
            $db: $db,
            $table: $db.itemConversions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> formulasRefs<T extends Object>(Expression<T> Function($$FormulasTableAnnotationComposer a) f) {
    final $$FormulasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.formulas,
      getReferencedColumn: (t) => t.outputItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulasTableAnnotationComposer(
            $db: $db,
            $table: $db.formulas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> formulaLinesRefs<T extends Object>(Expression<T> Function($$FormulaLinesTableAnnotationComposer a) f) {
    final $$FormulaLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.formulaLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulaLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.formulaLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> purchaseBillLinesRefs<T extends Object>(
    Expression<T> Function($$PurchaseBillLinesTableAnnotationComposer a) f,
  ) {
    final $$PurchaseBillLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.purchaseBillLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.purchaseBillLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> lotsRefs<T extends Object>(Expression<T> Function($$LotsTableAnnotationComposer a) f) {
    final $$LotsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.lots,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LotsTableAnnotationComposer(
            $db: $db,
            $table: $db.lots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> stockMovementsRefs<T extends Object>(
    Expression<T> Function($$StockMovementsTableAnnotationComposer a) f,
  ) {
    final $$StockMovementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stockMovements,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$StockMovementsTableAnnotationComposer(
            $db: $db,
            $table: $db.stockMovements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> productionRunsRefs<T extends Object>(
    Expression<T> Function($$ProductionRunsTableAnnotationComposer a) f,
  ) {
    final $$ProductionRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productionRuns,
      getReferencedColumn: (t) => t.outputItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProductionRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.productionRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> productionRunLinesRefs<T extends Object>(
    Expression<T> Function($$ProductionRunLinesTableAnnotationComposer a) f,
  ) {
    final $$ProductionRunLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productionRunLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProductionRunLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.productionRunLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> saleLinesRefs<T extends Object>(Expression<T> Function($$SaleLinesTableAnnotationComposer a) f) {
    final $$SaleLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.saleLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SaleLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.saleLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> creditNoteLinesRefs<T extends Object>(
    Expression<T> Function($$CreditNoteLinesTableAnnotationComposer a) f,
  ) {
    final $$CreditNoteLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.creditNoteLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNoteLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.creditNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> debitNoteLinesRefs<T extends Object>(
    Expression<T> Function($$DebitNoteLinesTableAnnotationComposer a) f,
  ) {
    final $$DebitNoteLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitNoteLines,
      getReferencedColumn: (t) => t.itemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNoteLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.debitNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ItemsTable,
          ItemRow,
          $$ItemsTableFilterComposer,
          $$ItemsTableOrderingComposer,
          $$ItemsTableAnnotationComposer,
          $$ItemsTableCreateCompanionBuilder,
          $$ItemsTableUpdateCompanionBuilder,
          (ItemRow, $$ItemsTableReferences),
          ItemRow,
          PrefetchHooks Function({
            bool itemConversionsRefs,
            bool formulasRefs,
            bool formulaLinesRefs,
            bool purchaseBillLinesRefs,
            bool lotsRefs,
            bool stockMovementsRefs,
            bool productionRunsRefs,
            bool productionRunLinesRefs,
            bool saleLinesRefs,
            bool creditNoteLinesRefs,
            bool debitNoteLinesRefs,
          })
        > {
  $$ItemsTableTableManager(_$AppDatabase db, $ItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<ItemKind> kind = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> stockUnit = const Value.absent(),
                Value<Tracking> tracking = const Value.absent(),
                Value<bool> expiryTracked = const Value.absent(),
                Value<int?> shelfLifeDays = const Value.absent(),
                Value<bool> warrantyTracked = const Value.absent(),
                Value<int?> warrantyMonths = const Value.absent(),
                Value<Rational> gstRate = const Value.absent(),
                Value<String> hsn = const Value.absent(),
                Value<Rational?> standardCost = const Value.absent(),
                Value<Rational?> salePrice = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<Rational?> minStock = const Value.absent(),
              }) => ItemsCompanion(
                id: id,
                name: name,
                kind: kind,
                category: category,
                stockUnit: stockUnit,
                tracking: tracking,
                expiryTracked: expiryTracked,
                shelfLifeDays: shelfLifeDays,
                warrantyTracked: warrantyTracked,
                warrantyMonths: warrantyMonths,
                gstRate: gstRate,
                hsn: hsn,
                standardCost: standardCost,
                salePrice: salePrice,
                archived: archived,
                minStock: minStock,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required ItemKind kind,
                Value<String> category = const Value.absent(),
                required String stockUnit,
                required Tracking tracking,
                Value<bool> expiryTracked = const Value.absent(),
                Value<int?> shelfLifeDays = const Value.absent(),
                Value<bool> warrantyTracked = const Value.absent(),
                Value<int?> warrantyMonths = const Value.absent(),
                required Rational gstRate,
                Value<String> hsn = const Value.absent(),
                Value<Rational?> standardCost = const Value.absent(),
                Value<Rational?> salePrice = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<Rational?> minStock = const Value.absent(),
              }) => ItemsCompanion.insert(
                id: id,
                name: name,
                kind: kind,
                category: category,
                stockUnit: stockUnit,
                tracking: tracking,
                expiryTracked: expiryTracked,
                shelfLifeDays: shelfLifeDays,
                warrantyTracked: warrantyTracked,
                warrantyMonths: warrantyMonths,
                gstRate: gstRate,
                hsn: hsn,
                standardCost: standardCost,
                salePrice: salePrice,
                archived: archived,
                minStock: minStock,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable<$ItemsTable, ItemRow>(table), $$ItemsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback:
              ({
                itemConversionsRefs = false,
                formulasRefs = false,
                formulaLinesRefs = false,
                purchaseBillLinesRefs = false,
                lotsRefs = false,
                stockMovementsRefs = false,
                productionRunsRefs = false,
                productionRunLinesRefs = false,
                saleLinesRefs = false,
                creditNoteLinesRefs = false,
                debitNoteLinesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (itemConversionsRefs) db.itemConversions,
                    if (formulasRefs) db.formulas,
                    if (formulaLinesRefs) db.formulaLines,
                    if (purchaseBillLinesRefs) db.purchaseBillLines,
                    if (lotsRefs) db.lots,
                    if (stockMovementsRefs) db.stockMovements,
                    if (productionRunsRefs) db.productionRuns,
                    if (productionRunLinesRefs) db.productionRunLines,
                    if (saleLinesRefs) db.saleLines,
                    if (creditNoteLinesRefs) db.creditNoteLines,
                    if (debitNoteLinesRefs) db.debitNoteLines,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (itemConversionsRefs)
                        await $_getPrefetchedDataByColumns<ItemRow, $ItemsTable, ConversionRow, $ItemConversionsTable>(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences._itemConversionsRefsTable(db),
                          managerFromTypedResult: (p0) => $$ItemsTableReferences(db, table, p0).itemConversionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (formulasRefs)
                        await $_getPrefetchedDataByColumns<ItemRow, $ItemsTable, FormulaRow, $FormulasTable>(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences._formulasRefsTable(db),
                          managerFromTypedResult: (p0) => $$ItemsTableReferences(db, table, p0).formulasRefs,
                          currentColumn: 'id',
                          referencedColumn: 'output_item_id',
                          typedResults: items,
                        ),
                      if (formulaLinesRefs)
                        await $_getPrefetchedDataByColumns<ItemRow, $ItemsTable, FormulaLineRow, $FormulaLinesTable>(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences._formulaLinesRefsTable(db),
                          managerFromTypedResult: (p0) => $$ItemsTableReferences(db, table, p0).formulaLinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (purchaseBillLinesRefs)
                        await $_getPrefetchedDataByColumns<
                          ItemRow,
                          $ItemsTable,
                          PurchaseLineRow,
                          $PurchaseBillLinesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences._purchaseBillLinesRefsTable(db),
                          managerFromTypedResult: (p0) => $$ItemsTableReferences(db, table, p0).purchaseBillLinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (lotsRefs)
                        await $_getPrefetchedDataByColumns<ItemRow, $ItemsTable, LotRow, $LotsTable>(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences._lotsRefsTable(db),
                          managerFromTypedResult: (p0) => $$ItemsTableReferences(db, table, p0).lotsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (stockMovementsRefs)
                        await $_getPrefetchedDataByColumns<ItemRow, $ItemsTable, MovementRow, $StockMovementsTable>(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences._stockMovementsRefsTable(db),
                          managerFromTypedResult: (p0) => $$ItemsTableReferences(db, table, p0).stockMovementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (productionRunsRefs)
                        await $_getPrefetchedDataByColumns<ItemRow, $ItemsTable, RunRow, $ProductionRunsTable>(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences._productionRunsRefsTable(db),
                          managerFromTypedResult: (p0) => $$ItemsTableReferences(db, table, p0).productionRunsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'output_item_id',
                          typedResults: items,
                        ),
                      if (productionRunLinesRefs)
                        await $_getPrefetchedDataByColumns<ItemRow, $ItemsTable, RunLineRow, $ProductionRunLinesTable>(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences._productionRunLinesRefsTable(db),
                          managerFromTypedResult: (p0) => $$ItemsTableReferences(db, table, p0).productionRunLinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (saleLinesRefs)
                        await $_getPrefetchedDataByColumns<ItemRow, $ItemsTable, SaleLineRow, $SaleLinesTable>(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences._saleLinesRefsTable(db),
                          managerFromTypedResult: (p0) => $$ItemsTableReferences(db, table, p0).saleLinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (creditNoteLinesRefs)
                        await $_getPrefetchedDataByColumns<
                          ItemRow,
                          $ItemsTable,
                          CreditNoteLineRow,
                          $CreditNoteLinesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences._creditNoteLinesRefsTable(db),
                          managerFromTypedResult: (p0) => $$ItemsTableReferences(db, table, p0).creditNoteLinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (debitNoteLinesRefs)
                        await $_getPrefetchedDataByColumns<
                          ItemRow,
                          $ItemsTable,
                          DebitNoteLineRow,
                          $DebitNoteLinesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences._debitNoteLinesRefsTable(db),
                          managerFromTypedResult: (p0) => $$ItemsTableReferences(db, table, p0).debitNoteLinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ItemsTable,
      ItemRow,
      $$ItemsTableFilterComposer,
      $$ItemsTableOrderingComposer,
      $$ItemsTableAnnotationComposer,
      $$ItemsTableCreateCompanionBuilder,
      $$ItemsTableUpdateCompanionBuilder,
      (ItemRow, $$ItemsTableReferences),
      ItemRow,
      PrefetchHooks Function({
        bool itemConversionsRefs,
        bool formulasRefs,
        bool formulaLinesRefs,
        bool purchaseBillLinesRefs,
        bool lotsRefs,
        bool stockMovementsRefs,
        bool productionRunsRefs,
        bool productionRunLinesRefs,
        bool saleLinesRefs,
        bool creditNoteLinesRefs,
        bool debitNoteLinesRefs,
      })
    >;
typedef $$ItemConversionsTableCreateCompanionBuilder = ItemConversionsCompanion Function({
  Value<int> id,
  required int itemId,
  required Rational fromQty,
  required String fromUnit,
  required Rational toQty,
  required String toUnit,
});
typedef $$ItemConversionsTableUpdateCompanionBuilder = ItemConversionsCompanion Function({
  Value<int> id,
  Value<int> itemId,
  Value<Rational> fromQty,
  Value<String> fromUnit,
  Value<Rational> toQty,
  Value<String> toUnit,
});

final class $$ItemConversionsTableReferences
    extends BaseReferences<_$AppDatabase, $ItemConversionsTable, ConversionRow> {
  $$ItemConversionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ItemsTable _itemIdTable(_$AppDatabase db) => db.items.createAlias('item_conversions__item_id__items__id');

  $$ItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<int>('item_id')!;

    final manager = $$ItemsTableTableManager($_db, $_db.items).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ItemConversionsTableFilterComposer extends Composer<_$AppDatabase, $ItemConversionsTable> {
  $$ItemConversionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get fromQty =>
      $composableBuilder(column: $table.fromQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get fromUnit =>
      $composableBuilder(column: $table.fromUnit, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get toQty =>
      $composableBuilder(column: $table.toQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get toUnit =>
      $composableBuilder(column: $table.toUnit, builder: (column) => ColumnFilters(column));

  $$ItemsTableFilterComposer get itemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItemConversionsTableOrderingComposer extends Composer<_$AppDatabase, $ItemConversionsTable> {
  $$ItemConversionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fromQty =>
      $composableBuilder(column: $table.fromQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fromUnit =>
      $composableBuilder(column: $table.fromUnit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get toQty =>
      $composableBuilder(column: $table.toQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get toUnit =>
      $composableBuilder(column: $table.toUnit, builder: (column) => ColumnOrderings(column));

  $$ItemsTableOrderingComposer get itemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItemConversionsTableAnnotationComposer extends Composer<_$AppDatabase, $ItemConversionsTable> {
  $$ItemConversionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get fromQty =>
      $composableBuilder(column: $table.fromQty, builder: (column) => column);

  GeneratedColumn<String> get fromUnit => $composableBuilder(column: $table.fromUnit, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get toQty =>
      $composableBuilder(column: $table.toQty, builder: (column) => column);

  GeneratedColumn<String> get toUnit => $composableBuilder(column: $table.toUnit, builder: (column) => column);

  $$ItemsTableAnnotationComposer get itemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItemConversionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ItemConversionsTable,
          ConversionRow,
          $$ItemConversionsTableFilterComposer,
          $$ItemConversionsTableOrderingComposer,
          $$ItemConversionsTableAnnotationComposer,
          $$ItemConversionsTableCreateCompanionBuilder,
          $$ItemConversionsTableUpdateCompanionBuilder,
          (ConversionRow, $$ItemConversionsTableReferences),
          ConversionRow,
          PrefetchHooks Function({bool itemId})
        > {
  $$ItemConversionsTableTableManager(_$AppDatabase db, $ItemConversionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ItemConversionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ItemConversionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ItemConversionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<Rational> fromQty = const Value.absent(),
                Value<String> fromUnit = const Value.absent(),
                Value<Rational> toQty = const Value.absent(),
                Value<String> toUnit = const Value.absent(),
              }) => ItemConversionsCompanion(
                id: id,
                itemId: itemId,
                fromQty: fromQty,
                fromUnit: fromUnit,
                toQty: toQty,
                toUnit: toUnit,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int itemId,
                required Rational fromQty,
                required String fromUnit,
                required Rational toQty,
                required String toUnit,
              }) => ItemConversionsCompanion.insert(
                id: id,
                itemId: itemId,
                fromQty: fromQty,
                fromUnit: fromUnit,
                toQty: toQty,
                toUnit: toUnit,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ItemConversionsTable, ConversionRow>(table),
                  $$ItemConversionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false}) {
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
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $$ItemConversionsTableReferences._itemIdTable(db),
                        referencedColumn: $$ItemConversionsTableReferences._itemIdTable(db).id,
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

typedef $$ItemConversionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ItemConversionsTable,
      ConversionRow,
      $$ItemConversionsTableFilterComposer,
      $$ItemConversionsTableOrderingComposer,
      $$ItemConversionsTableAnnotationComposer,
      $$ItemConversionsTableCreateCompanionBuilder,
      $$ItemConversionsTableUpdateCompanionBuilder,
      (ConversionRow, $$ItemConversionsTableReferences),
      ConversionRow,
      PrefetchHooks Function({bool itemId})
    >;
typedef $$SuppliersTableCreateCompanionBuilder = SuppliersCompanion Function({
  Value<int> id,
  required String name,
  Value<String> phone,
  Value<String?> gstin,
  Value<String?> stateCode,
  Value<String> address,
  Value<int> leadDays,
  Value<String> notes,
  Value<bool> archived,
  Value<Rational> openingDue,
});
typedef $$SuppliersTableUpdateCompanionBuilder = SuppliersCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> phone,
  Value<String?> gstin,
  Value<String?> stateCode,
  Value<String> address,
  Value<int> leadDays,
  Value<String> notes,
  Value<bool> archived,
  Value<Rational> openingDue,
});

final class $$SuppliersTableReferences extends BaseReferences<_$AppDatabase, $SuppliersTable, SupplierRow> {
  $$SuppliersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PurchaseBillsTable, List<PurchaseBillRow>> _purchaseBillsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.purchaseBills, aliasName: 'suppliers__id__purchase_bills__supplier_id');

  $$PurchaseBillsTableProcessedTableManager get purchaseBillsRefs {
    final manager = $$PurchaseBillsTableTableManager(
      $_db,
      $_db.purchaseBills,
    ).filter((f) => f.supplierId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_purchaseBillsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$DebitNotesTable, List<DebitNoteRow>> _debitNotesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.debitNotes, aliasName: 'suppliers__id__debit_notes__supplier_id');

  $$DebitNotesTableProcessedTableManager get debitNotesRefs {
    final manager = $$DebitNotesTableTableManager(
      $_db,
      $_db.debitNotes,
    ).filter((f) => f.supplierId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_debitNotesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$SupplierPaymentsTable, List<SupplierPaymentRow>> _supplierPaymentsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.supplierPayments, aliasName: 'suppliers__id__supplier_payments__supplier_id');

  $$SupplierPaymentsTableProcessedTableManager get supplierPaymentsRefs {
    final manager = $$SupplierPaymentsTableTableManager(
      $_db,
      $_db.supplierPayments,
    ).filter((f) => f.supplierId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_supplierPaymentsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$SuppliersTableFilterComposer extends Composer<_$AppDatabase, $SuppliersTable> {
  $$SuppliersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gstin =>
      $composableBuilder(column: $table.gstin, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get stateCode =>
      $composableBuilder(column: $table.stateCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get leadDays =>
      $composableBuilder(column: $table.leadDays, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get openingDue =>
      $composableBuilder(column: $table.openingDue, builder: (column) => ColumnWithTypeConverterFilters(column));

  Expression<bool> purchaseBillsRefs(Expression<bool> Function($$PurchaseBillsTableFilterComposer f) f) {
    final $$PurchaseBillsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.supplierId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableFilterComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> debitNotesRefs(Expression<bool> Function($$DebitNotesTableFilterComposer f) f) {
    final $$DebitNotesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitNotes,
      getReferencedColumn: (t) => t.supplierId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNotesTableFilterComposer(
            $db: $db,
            $table: $db.debitNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> supplierPaymentsRefs(Expression<bool> Function($$SupplierPaymentsTableFilterComposer f) f) {
    final $$SupplierPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.supplierPayments,
      getReferencedColumn: (t) => t.supplierId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SupplierPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.supplierPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SuppliersTableOrderingComposer extends Composer<_$AppDatabase, $SuppliersTable> {
  $$SuppliersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gstin =>
      $composableBuilder(column: $table.gstin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stateCode =>
      $composableBuilder(column: $table.stateCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get leadDays =>
      $composableBuilder(column: $table.leadDays, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get openingDue =>
      $composableBuilder(column: $table.openingDue, builder: (column) => ColumnOrderings(column));
}

class $$SuppliersTableAnnotationComposer extends Composer<_$AppDatabase, $SuppliersTable> {
  $$SuppliersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get phone => $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get gstin => $composableBuilder(column: $table.gstin, builder: (column) => column);

  GeneratedColumn<String> get stateCode => $composableBuilder(column: $table.stateCode, builder: (column) => column);

  GeneratedColumn<String> get address => $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<int> get leadDays => $composableBuilder(column: $table.leadDays, builder: (column) => column);

  GeneratedColumn<String> get notes => $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get archived => $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get openingDue =>
      $composableBuilder(column: $table.openingDue, builder: (column) => column);

  Expression<T> purchaseBillsRefs<T extends Object>(
    Expression<T> Function($$PurchaseBillsTableAnnotationComposer a) f,
  ) {
    final $$PurchaseBillsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.supplierId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableAnnotationComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> debitNotesRefs<T extends Object>(Expression<T> Function($$DebitNotesTableAnnotationComposer a) f) {
    final $$DebitNotesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitNotes,
      getReferencedColumn: (t) => t.supplierId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNotesTableAnnotationComposer(
            $db: $db,
            $table: $db.debitNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> supplierPaymentsRefs<T extends Object>(
    Expression<T> Function($$SupplierPaymentsTableAnnotationComposer a) f,
  ) {
    final $$SupplierPaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.supplierPayments,
      getReferencedColumn: (t) => t.supplierId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SupplierPaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.supplierPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SuppliersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SuppliersTable,
          SupplierRow,
          $$SuppliersTableFilterComposer,
          $$SuppliersTableOrderingComposer,
          $$SuppliersTableAnnotationComposer,
          $$SuppliersTableCreateCompanionBuilder,
          $$SuppliersTableUpdateCompanionBuilder,
          (SupplierRow, $$SuppliersTableReferences),
          SupplierRow,
          PrefetchHooks Function({bool purchaseBillsRefs, bool debitNotesRefs, bool supplierPaymentsRefs})
        > {
  $$SuppliersTableTableManager(_$AppDatabase db, $SuppliersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SuppliersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SuppliersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SuppliersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String?> gstin = const Value.absent(),
                Value<String?> stateCode = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<int> leadDays = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<Rational> openingDue = const Value.absent(),
              }) => SuppliersCompanion(
                id: id,
                name: name,
                phone: phone,
                gstin: gstin,
                stateCode: stateCode,
                address: address,
                leadDays: leadDays,
                notes: notes,
                archived: archived,
                openingDue: openingDue,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> phone = const Value.absent(),
                Value<String?> gstin = const Value.absent(),
                Value<String?> stateCode = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<int> leadDays = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<Rational> openingDue = const Value.absent(),
              }) => SuppliersCompanion.insert(
                id: id,
                name: name,
                phone: phone,
                gstin: gstin,
                stateCode: stateCode,
                address: address,
                leadDays: leadDays,
                notes: notes,
                archived: archived,
                openingDue: openingDue,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$SuppliersTable, SupplierRow>(table), $$SuppliersTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({purchaseBillsRefs = false, debitNotesRefs = false, supplierPaymentsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (purchaseBillsRefs) db.purchaseBills,
                if (debitNotesRefs) db.debitNotes,
                if (supplierPaymentsRefs) db.supplierPayments,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (purchaseBillsRefs)
                    await $_getPrefetchedDataByColumns<
                      SupplierRow,
                      $SuppliersTable,
                      PurchaseBillRow,
                      $PurchaseBillsTable
                    >(
                      currentTable: table,
                      referencedTable: $$SuppliersTableReferences._purchaseBillsRefsTable(db),
                      managerFromTypedResult: (p0) => $$SuppliersTableReferences(db, table, p0).purchaseBillsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'supplier_id',
                      typedResults: items,
                    ),
                  if (debitNotesRefs)
                    await $_getPrefetchedDataByColumns<SupplierRow, $SuppliersTable, DebitNoteRow, $DebitNotesTable>(
                      currentTable: table,
                      referencedTable: $$SuppliersTableReferences._debitNotesRefsTable(db),
                      managerFromTypedResult: (p0) => $$SuppliersTableReferences(db, table, p0).debitNotesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'supplier_id',
                      typedResults: items,
                    ),
                  if (supplierPaymentsRefs)
                    await $_getPrefetchedDataByColumns<
                      SupplierRow,
                      $SuppliersTable,
                      SupplierPaymentRow,
                      $SupplierPaymentsTable
                    >(
                      currentTable: table,
                      referencedTable: $$SuppliersTableReferences._supplierPaymentsRefsTable(db),
                      managerFromTypedResult: (p0) => $$SuppliersTableReferences(db, table, p0).supplierPaymentsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'supplier_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SuppliersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SuppliersTable,
      SupplierRow,
      $$SuppliersTableFilterComposer,
      $$SuppliersTableOrderingComposer,
      $$SuppliersTableAnnotationComposer,
      $$SuppliersTableCreateCompanionBuilder,
      $$SuppliersTableUpdateCompanionBuilder,
      (SupplierRow, $$SuppliersTableReferences),
      SupplierRow,
      PrefetchHooks Function({bool purchaseBillsRefs, bool debitNotesRefs, bool supplierPaymentsRefs})
    >;
typedef $$FormulasTableCreateCompanionBuilder = FormulasCompanion Function({
  Value<int> id,
  required int outputItemId,
  required Rational outputQty,
  required String outputUnit,
  Value<Rational> overheadPerUnit,
  Value<OutputMode> outputMode,
  Value<Rational> yieldPct,
});
typedef $$FormulasTableUpdateCompanionBuilder = FormulasCompanion Function({
  Value<int> id,
  Value<int> outputItemId,
  Value<Rational> outputQty,
  Value<String> outputUnit,
  Value<Rational> overheadPerUnit,
  Value<OutputMode> outputMode,
  Value<Rational> yieldPct,
});

final class $$FormulasTableReferences extends BaseReferences<_$AppDatabase, $FormulasTable, FormulaRow> {
  $$FormulasTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ItemsTable _outputItemIdTable(_$AppDatabase db) =>
      db.items.createAlias('formulas__output_item_id__items__id');

  $$ItemsTableProcessedTableManager get outputItemId {
    final $_column = $_itemColumn<int>('output_item_id')!;

    final manager = $$ItemsTableTableManager($_db, $_db.items).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_outputItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$FormulaLinesTable, List<FormulaLineRow>> _formulaLinesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.formulaLines, aliasName: 'formulas__id__formula_lines__formula_id');

  $$FormulaLinesTableProcessedTableManager get formulaLinesRefs {
    final manager = $$FormulaLinesTableTableManager(
      $_db,
      $_db.formulaLines,
    ).filter((f) => f.formulaId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_formulaLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$FormulaDirectCostsTable, List<DirectCostRow>> _formulaDirectCostsRefsTable(
    _$AppDatabase db,
  ) =>
      MultiTypedResultKey.fromTable(db.formulaDirectCosts, aliasName: 'formulas__id__formula_direct_costs__formula_id');

  $$FormulaDirectCostsTableProcessedTableManager get formulaDirectCostsRefs {
    final manager = $$FormulaDirectCostsTableTableManager(
      $_db,
      $_db.formulaDirectCosts,
    ).filter((f) => f.formulaId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_formulaDirectCostsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$FormulasTableFilterComposer extends Composer<_$AppDatabase, $FormulasTable> {
  $$FormulasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get outputQty =>
      $composableBuilder(column: $table.outputQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get outputUnit =>
      $composableBuilder(column: $table.outputUnit, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get overheadPerUnit =>
      $composableBuilder(column: $table.overheadPerUnit, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<OutputMode, OutputMode, String> get outputMode =>
      $composableBuilder(column: $table.outputMode, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get yieldPct =>
      $composableBuilder(column: $table.yieldPct, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$ItemsTableFilterComposer get outputItemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outputItemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> formulaLinesRefs(Expression<bool> Function($$FormulaLinesTableFilterComposer f) f) {
    final $$FormulaLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.formulaLines,
      getReferencedColumn: (t) => t.formulaId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulaLinesTableFilterComposer(
            $db: $db,
            $table: $db.formulaLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> formulaDirectCostsRefs(Expression<bool> Function($$FormulaDirectCostsTableFilterComposer f) f) {
    final $$FormulaDirectCostsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.formulaDirectCosts,
      getReferencedColumn: (t) => t.formulaId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulaDirectCostsTableFilterComposer(
            $db: $db,
            $table: $db.formulaDirectCosts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FormulasTableOrderingComposer extends Composer<_$AppDatabase, $FormulasTable> {
  $$FormulasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get outputQty =>
      $composableBuilder(column: $table.outputQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get outputUnit =>
      $composableBuilder(column: $table.outputUnit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get overheadPerUnit =>
      $composableBuilder(column: $table.overheadPerUnit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get outputMode =>
      $composableBuilder(column: $table.outputMode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get yieldPct =>
      $composableBuilder(column: $table.yieldPct, builder: (column) => ColumnOrderings(column));

  $$ItemsTableOrderingComposer get outputItemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outputItemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FormulasTableAnnotationComposer extends Composer<_$AppDatabase, $FormulasTable> {
  $$FormulasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get outputQty =>
      $composableBuilder(column: $table.outputQty, builder: (column) => column);

  GeneratedColumn<String> get outputUnit => $composableBuilder(column: $table.outputUnit, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get overheadPerUnit =>
      $composableBuilder(column: $table.overheadPerUnit, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OutputMode, String> get outputMode =>
      $composableBuilder(column: $table.outputMode, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get yieldPct =>
      $composableBuilder(column: $table.yieldPct, builder: (column) => column);

  $$ItemsTableAnnotationComposer get outputItemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outputItemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> formulaLinesRefs<T extends Object>(Expression<T> Function($$FormulaLinesTableAnnotationComposer a) f) {
    final $$FormulaLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.formulaLines,
      getReferencedColumn: (t) => t.formulaId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulaLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.formulaLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> formulaDirectCostsRefs<T extends Object>(
    Expression<T> Function($$FormulaDirectCostsTableAnnotationComposer a) f,
  ) {
    final $$FormulaDirectCostsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.formulaDirectCosts,
      getReferencedColumn: (t) => t.formulaId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulaDirectCostsTableAnnotationComposer(
            $db: $db,
            $table: $db.formulaDirectCosts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FormulasTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FormulasTable,
          FormulaRow,
          $$FormulasTableFilterComposer,
          $$FormulasTableOrderingComposer,
          $$FormulasTableAnnotationComposer,
          $$FormulasTableCreateCompanionBuilder,
          $$FormulasTableUpdateCompanionBuilder,
          (FormulaRow, $$FormulasTableReferences),
          FormulaRow,
          PrefetchHooks Function({bool outputItemId, bool formulaLinesRefs, bool formulaDirectCostsRefs})
        > {
  $$FormulasTableTableManager(_$AppDatabase db, $FormulasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$FormulasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$FormulasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$FormulasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> outputItemId = const Value.absent(),
                Value<Rational> outputQty = const Value.absent(),
                Value<String> outputUnit = const Value.absent(),
                Value<Rational> overheadPerUnit = const Value.absent(),
                Value<OutputMode> outputMode = const Value.absent(),
                Value<Rational> yieldPct = const Value.absent(),
              }) => FormulasCompanion(
                id: id,
                outputItemId: outputItemId,
                outputQty: outputQty,
                outputUnit: outputUnit,
                overheadPerUnit: overheadPerUnit,
                outputMode: outputMode,
                yieldPct: yieldPct,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int outputItemId,
                required Rational outputQty,
                required String outputUnit,
                Value<Rational> overheadPerUnit = const Value.absent(),
                Value<OutputMode> outputMode = const Value.absent(),
                Value<Rational> yieldPct = const Value.absent(),
              }) => FormulasCompanion.insert(
                id: id,
                outputItemId: outputItemId,
                outputQty: outputQty,
                outputUnit: outputUnit,
                overheadPerUnit: overheadPerUnit,
                outputMode: outputMode,
                yieldPct: yieldPct,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$FormulasTable, FormulaRow>(table), $$FormulasTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({outputItemId = false, formulaLinesRefs = false, formulaDirectCostsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (formulaLinesRefs) db.formulaLines,
                if (formulaDirectCostsRefs) db.formulaDirectCosts,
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
                    if (outputItemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.outputItemId,
                        referencedTable: $$FormulasTableReferences._outputItemIdTable(db),
                        referencedColumn: $$FormulasTableReferences._outputItemIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (formulaLinesRefs)
                    await $_getPrefetchedDataByColumns<FormulaRow, $FormulasTable, FormulaLineRow, $FormulaLinesTable>(
                      currentTable: table,
                      referencedTable: $$FormulasTableReferences._formulaLinesRefsTable(db),
                      managerFromTypedResult: (p0) => $$FormulasTableReferences(db, table, p0).formulaLinesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'formula_id',
                      typedResults: items,
                    ),
                  if (formulaDirectCostsRefs)
                    await $_getPrefetchedDataByColumns<
                      FormulaRow,
                      $FormulasTable,
                      DirectCostRow,
                      $FormulaDirectCostsTable
                    >(
                      currentTable: table,
                      referencedTable: $$FormulasTableReferences._formulaDirectCostsRefsTable(db),
                      managerFromTypedResult: (p0) => $$FormulasTableReferences(db, table, p0).formulaDirectCostsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'formula_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$FormulasTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FormulasTable,
      FormulaRow,
      $$FormulasTableFilterComposer,
      $$FormulasTableOrderingComposer,
      $$FormulasTableAnnotationComposer,
      $$FormulasTableCreateCompanionBuilder,
      $$FormulasTableUpdateCompanionBuilder,
      (FormulaRow, $$FormulasTableReferences),
      FormulaRow,
      PrefetchHooks Function({bool outputItemId, bool formulaLinesRefs, bool formulaDirectCostsRefs})
    >;
typedef $$FormulaLinesTableCreateCompanionBuilder = FormulaLinesCompanion Function({
  Value<int> id,
  required int formulaId,
  required int sortOrder,
  required int itemId,
  required Rational qty,
  required String unit,
  Value<Rational> wastagePct,
});
typedef $$FormulaLinesTableUpdateCompanionBuilder = FormulaLinesCompanion Function({
  Value<int> id,
  Value<int> formulaId,
  Value<int> sortOrder,
  Value<int> itemId,
  Value<Rational> qty,
  Value<String> unit,
  Value<Rational> wastagePct,
});

final class $$FormulaLinesTableReferences extends BaseReferences<_$AppDatabase, $FormulaLinesTable, FormulaLineRow> {
  $$FormulaLinesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FormulasTable _formulaIdTable(_$AppDatabase db) =>
      db.formulas.createAlias('formula_lines__formula_id__formulas__id');

  $$FormulasTableProcessedTableManager get formulaId {
    final $_column = $_itemColumn<int>('formula_id')!;

    final manager = $$FormulasTableTableManager($_db, $_db.formulas).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_formulaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $ItemsTable _itemIdTable(_$AppDatabase db) => db.items.createAlias('formula_lines__item_id__items__id');

  $$ItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<int>('item_id')!;

    final manager = $$ItemsTableTableManager($_db, $_db.items).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$FormulaLinesTableFilterComposer extends Composer<_$AppDatabase, $FormulaLinesTable> {
  $$FormulaLinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get unit => $composableBuilder(column: $table.unit, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get wastagePct =>
      $composableBuilder(column: $table.wastagePct, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$FormulasTableFilterComposer get formulaId {
    final $$FormulasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.formulaId,
      referencedTable: $db.formulas,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulasTableFilterComposer(
            $db: $db,
            $table: $db.formulas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableFilterComposer get itemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FormulaLinesTableOrderingComposer extends Composer<_$AppDatabase, $FormulaLinesTable> {
  $$FormulaLinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get wastagePct =>
      $composableBuilder(column: $table.wastagePct, builder: (column) => ColumnOrderings(column));

  $$FormulasTableOrderingComposer get formulaId {
    final $$FormulasTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.formulaId,
      referencedTable: $db.formulas,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulasTableOrderingComposer(
            $db: $db,
            $table: $db.formulas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableOrderingComposer get itemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FormulaLinesTableAnnotationComposer extends Composer<_$AppDatabase, $FormulaLinesTable> {
  $$FormulaLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get sortOrder => $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  GeneratedColumn<String> get unit => $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get wastagePct =>
      $composableBuilder(column: $table.wastagePct, builder: (column) => column);

  $$FormulasTableAnnotationComposer get formulaId {
    final $$FormulasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.formulaId,
      referencedTable: $db.formulas,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulasTableAnnotationComposer(
            $db: $db,
            $table: $db.formulas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableAnnotationComposer get itemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FormulaLinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FormulaLinesTable,
          FormulaLineRow,
          $$FormulaLinesTableFilterComposer,
          $$FormulaLinesTableOrderingComposer,
          $$FormulaLinesTableAnnotationComposer,
          $$FormulaLinesTableCreateCompanionBuilder,
          $$FormulaLinesTableUpdateCompanionBuilder,
          (FormulaLineRow, $$FormulaLinesTableReferences),
          FormulaLineRow,
          PrefetchHooks Function({bool formulaId, bool itemId})
        > {
  $$FormulaLinesTableTableManager(_$AppDatabase db, $FormulaLinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$FormulaLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$FormulaLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$FormulaLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> formulaId = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<Rational> qty = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<Rational> wastagePct = const Value.absent(),
              }) => FormulaLinesCompanion(
                id: id,
                formulaId: formulaId,
                sortOrder: sortOrder,
                itemId: itemId,
                qty: qty,
                unit: unit,
                wastagePct: wastagePct,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int formulaId,
                required int sortOrder,
                required int itemId,
                required Rational qty,
                required String unit,
                Value<Rational> wastagePct = const Value.absent(),
              }) => FormulaLinesCompanion.insert(
                id: id,
                formulaId: formulaId,
                sortOrder: sortOrder,
                itemId: itemId,
                qty: qty,
                unit: unit,
                wastagePct: wastagePct,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FormulaLinesTable, FormulaLineRow>(table),
                  $$FormulaLinesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({formulaId = false, itemId = false}) {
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
                    if (formulaId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.formulaId,
                        referencedTable: $$FormulaLinesTableReferences._formulaIdTable(db),
                        referencedColumn: $$FormulaLinesTableReferences._formulaIdTable(db).id,
                      ) as T;
                    }
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $$FormulaLinesTableReferences._itemIdTable(db),
                        referencedColumn: $$FormulaLinesTableReferences._itemIdTable(db).id,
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

typedef $$FormulaLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FormulaLinesTable,
      FormulaLineRow,
      $$FormulaLinesTableFilterComposer,
      $$FormulaLinesTableOrderingComposer,
      $$FormulaLinesTableAnnotationComposer,
      $$FormulaLinesTableCreateCompanionBuilder,
      $$FormulaLinesTableUpdateCompanionBuilder,
      (FormulaLineRow, $$FormulaLinesTableReferences),
      FormulaLineRow,
      PrefetchHooks Function({bool formulaId, bool itemId})
    >;
typedef $$FormulaDirectCostsTableCreateCompanionBuilder = FormulaDirectCostsCompanion Function({
  Value<int> id,
  required int formulaId,
  required int sortOrder,
  required String name,
  required Rational amount,
  Value<bool> perUnit,
});
typedef $$FormulaDirectCostsTableUpdateCompanionBuilder = FormulaDirectCostsCompanion Function({
  Value<int> id,
  Value<int> formulaId,
  Value<int> sortOrder,
  Value<String> name,
  Value<Rational> amount,
  Value<bool> perUnit,
});

final class $$FormulaDirectCostsTableReferences
    extends BaseReferences<_$AppDatabase, $FormulaDirectCostsTable, DirectCostRow> {
  $$FormulaDirectCostsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FormulasTable _formulaIdTable(_$AppDatabase db) =>
      db.formulas.createAlias('formula_direct_costs__formula_id__formulas__id');

  $$FormulasTableProcessedTableManager get formulaId {
    final $_column = $_itemColumn<int>('formula_id')!;

    final manager = $$FormulasTableTableManager($_db, $_db.formulas).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_formulaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$FormulaDirectCostsTableFilterComposer extends Composer<_$AppDatabase, $FormulaDirectCostsTable> {
  $$FormulaDirectCostsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get perUnit =>
      $composableBuilder(column: $table.perUnit, builder: (column) => ColumnFilters(column));

  $$FormulasTableFilterComposer get formulaId {
    final $$FormulasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.formulaId,
      referencedTable: $db.formulas,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulasTableFilterComposer(
            $db: $db,
            $table: $db.formulas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FormulaDirectCostsTableOrderingComposer extends Composer<_$AppDatabase, $FormulaDirectCostsTable> {
  $$FormulaDirectCostsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get perUnit =>
      $composableBuilder(column: $table.perUnit, builder: (column) => ColumnOrderings(column));

  $$FormulasTableOrderingComposer get formulaId {
    final $$FormulasTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.formulaId,
      referencedTable: $db.formulas,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulasTableOrderingComposer(
            $db: $db,
            $table: $db.formulas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FormulaDirectCostsTableAnnotationComposer extends Composer<_$AppDatabase, $FormulaDirectCostsTable> {
  $$FormulaDirectCostsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get sortOrder => $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<bool> get perUnit => $composableBuilder(column: $table.perUnit, builder: (column) => column);

  $$FormulasTableAnnotationComposer get formulaId {
    final $$FormulasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.formulaId,
      referencedTable: $db.formulas,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$FormulasTableAnnotationComposer(
            $db: $db,
            $table: $db.formulas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FormulaDirectCostsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FormulaDirectCostsTable,
          DirectCostRow,
          $$FormulaDirectCostsTableFilterComposer,
          $$FormulaDirectCostsTableOrderingComposer,
          $$FormulaDirectCostsTableAnnotationComposer,
          $$FormulaDirectCostsTableCreateCompanionBuilder,
          $$FormulaDirectCostsTableUpdateCompanionBuilder,
          (DirectCostRow, $$FormulaDirectCostsTableReferences),
          DirectCostRow,
          PrefetchHooks Function({bool formulaId})
        > {
  $$FormulaDirectCostsTableTableManager(_$AppDatabase db, $FormulaDirectCostsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$FormulaDirectCostsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$FormulaDirectCostsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$FormulaDirectCostsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> formulaId = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<Rational> amount = const Value.absent(),
                Value<bool> perUnit = const Value.absent(),
              }) => FormulaDirectCostsCompanion(
                id: id,
                formulaId: formulaId,
                sortOrder: sortOrder,
                name: name,
                amount: amount,
                perUnit: perUnit,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int formulaId,
                required int sortOrder,
                required String name,
                required Rational amount,
                Value<bool> perUnit = const Value.absent(),
              }) => FormulaDirectCostsCompanion.insert(
                id: id,
                formulaId: formulaId,
                sortOrder: sortOrder,
                name: name,
                amount: amount,
                perUnit: perUnit,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FormulaDirectCostsTable, DirectCostRow>(table),
                  $$FormulaDirectCostsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({formulaId = false}) {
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
                    if (formulaId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.formulaId,
                        referencedTable: $$FormulaDirectCostsTableReferences._formulaIdTable(db),
                        referencedColumn: $$FormulaDirectCostsTableReferences._formulaIdTable(db).id,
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

typedef $$FormulaDirectCostsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FormulaDirectCostsTable,
      DirectCostRow,
      $$FormulaDirectCostsTableFilterComposer,
      $$FormulaDirectCostsTableOrderingComposer,
      $$FormulaDirectCostsTableAnnotationComposer,
      $$FormulaDirectCostsTableCreateCompanionBuilder,
      $$FormulaDirectCostsTableUpdateCompanionBuilder,
      (DirectCostRow, $$FormulaDirectCostsTableReferences),
      DirectCostRow,
      PrefetchHooks Function({bool formulaId})
    >;
typedef $$PurchaseBillsTableCreateCompanionBuilder = PurchaseBillsCompanion Function({
  Value<int> id,
  Value<int?> supplierId,
  Value<String> billNo,
  required DateTime billDate,
  required GstScheme gstScheme,
  Value<bool> interState,
  Value<Rational> billDiscount,
  required Rational taxable,
  required Rational gst,
  required Rational charges,
  required Rational payable,
  Value<String> notes,
  Value<bool> reversed,
  Value<DateTime> createdAt,
  Value<String?> irn,
  Value<Rational?> eInvoiceTotal,
});
typedef $$PurchaseBillsTableUpdateCompanionBuilder = PurchaseBillsCompanion Function({
  Value<int> id,
  Value<int?> supplierId,
  Value<String> billNo,
  Value<DateTime> billDate,
  Value<GstScheme> gstScheme,
  Value<bool> interState,
  Value<Rational> billDiscount,
  Value<Rational> taxable,
  Value<Rational> gst,
  Value<Rational> charges,
  Value<Rational> payable,
  Value<String> notes,
  Value<bool> reversed,
  Value<DateTime> createdAt,
  Value<String?> irn,
  Value<Rational?> eInvoiceTotal,
});

final class $$PurchaseBillsTableReferences extends BaseReferences<_$AppDatabase, $PurchaseBillsTable, PurchaseBillRow> {
  $$PurchaseBillsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SuppliersTable _supplierIdTable(_$AppDatabase db) =>
      db.suppliers.createAlias('purchase_bills__supplier_id__suppliers__id');

  $$SuppliersTableProcessedTableManager? get supplierId {
    final $_column = $_itemColumn<int>('supplier_id');
    if ($_column == null) return null;
    final manager = $$SuppliersTableTableManager($_db, $_db.suppliers).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_supplierIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$PurchaseBillLinesTable, List<PurchaseLineRow>> _purchaseBillLinesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.purchaseBillLines,
    aliasName: 'purchase_bills__id__purchase_bill_lines__bill_id',
  );

  $$PurchaseBillLinesTableProcessedTableManager get purchaseBillLinesRefs {
    final manager = $$PurchaseBillLinesTableTableManager(
      $_db,
      $_db.purchaseBillLines,
    ).filter((f) => f.billId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_purchaseBillLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PurchaseChargesTable, List<PurchaseChargeRow>> _purchaseChargesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.purchaseCharges, aliasName: 'purchase_bills__id__purchase_charges__bill_id');

  $$PurchaseChargesTableProcessedTableManager get purchaseChargesRefs {
    final manager = $$PurchaseChargesTableTableManager(
      $_db,
      $_db.purchaseCharges,
    ).filter((f) => f.billId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_purchaseChargesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$DebitNotesTable, List<DebitNoteRow>> _debitNotesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.debitNotes, aliasName: 'purchase_bills__id__debit_notes__bill_id');

  $$DebitNotesTableProcessedTableManager get debitNotesRefs {
    final manager = $$DebitNotesTableTableManager(
      $_db,
      $_db.debitNotes,
    ).filter((f) => f.billId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_debitNotesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$SupplierPaymentsTable, List<SupplierPaymentRow>> _supplierPaymentsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.supplierPayments, aliasName: 'purchase_bills__id__supplier_payments__bill_id');

  $$SupplierPaymentsTableProcessedTableManager get supplierPaymentsRefs {
    final manager = $$SupplierPaymentsTableTableManager(
      $_db,
      $_db.supplierPayments,
    ).filter((f) => f.billId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_supplierPaymentsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$PurchaseBillsTableFilterComposer extends Composer<_$AppDatabase, $PurchaseBillsTable> {
  $$PurchaseBillsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get billNo =>
      $composableBuilder(column: $table.billNo, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get billDate =>
      $composableBuilder(column: $table.billDate, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<GstScheme, GstScheme, String> get gstScheme =>
      $composableBuilder(column: $table.gstScheme, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get interState =>
      $composableBuilder(column: $table.interState, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get billDiscount =>
      $composableBuilder(column: $table.billDiscount, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get charges =>
      $composableBuilder(column: $table.charges, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get payable =>
      $composableBuilder(column: $table.payable, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get reversed =>
      $composableBuilder(column: $table.reversed, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get irn => $composableBuilder(column: $table.irn, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational?, Rational, String> get eInvoiceTotal =>
      $composableBuilder(column: $table.eInvoiceTotal, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$SuppliersTableFilterComposer get supplierId {
    final $$SuppliersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplierId,
      referencedTable: $db.suppliers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SuppliersTableFilterComposer(
            $db: $db,
            $table: $db.suppliers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> purchaseBillLinesRefs(Expression<bool> Function($$PurchaseBillLinesTableFilterComposer f) f) {
    final $$PurchaseBillLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.purchaseBillLines,
      getReferencedColumn: (t) => t.billId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillLinesTableFilterComposer(
            $db: $db,
            $table: $db.purchaseBillLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> purchaseChargesRefs(Expression<bool> Function($$PurchaseChargesTableFilterComposer f) f) {
    final $$PurchaseChargesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.purchaseCharges,
      getReferencedColumn: (t) => t.billId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseChargesTableFilterComposer(
            $db: $db,
            $table: $db.purchaseCharges,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> debitNotesRefs(Expression<bool> Function($$DebitNotesTableFilterComposer f) f) {
    final $$DebitNotesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitNotes,
      getReferencedColumn: (t) => t.billId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNotesTableFilterComposer(
            $db: $db,
            $table: $db.debitNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> supplierPaymentsRefs(Expression<bool> Function($$SupplierPaymentsTableFilterComposer f) f) {
    final $$SupplierPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.supplierPayments,
      getReferencedColumn: (t) => t.billId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SupplierPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.supplierPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PurchaseBillsTableOrderingComposer extends Composer<_$AppDatabase, $PurchaseBillsTable> {
  $$PurchaseBillsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get billNo =>
      $composableBuilder(column: $table.billNo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get billDate =>
      $composableBuilder(column: $table.billDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gstScheme =>
      $composableBuilder(column: $table.gstScheme, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get interState =>
      $composableBuilder(column: $table.interState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get billDiscount =>
      $composableBuilder(column: $table.billDiscount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get charges =>
      $composableBuilder(column: $table.charges, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payable =>
      $composableBuilder(column: $table.payable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get reversed =>
      $composableBuilder(column: $table.reversed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get irn =>
      $composableBuilder(column: $table.irn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get eInvoiceTotal =>
      $composableBuilder(column: $table.eInvoiceTotal, builder: (column) => ColumnOrderings(column));

  $$SuppliersTableOrderingComposer get supplierId {
    final $$SuppliersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplierId,
      referencedTable: $db.suppliers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SuppliersTableOrderingComposer(
            $db: $db,
            $table: $db.suppliers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PurchaseBillsTableAnnotationComposer extends Composer<_$AppDatabase, $PurchaseBillsTable> {
  $$PurchaseBillsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get billNo => $composableBuilder(column: $table.billNo, builder: (column) => column);

  GeneratedColumn<DateTime> get billDate => $composableBuilder(column: $table.billDate, builder: (column) => column);

  GeneratedColumnWithTypeConverter<GstScheme, String> get gstScheme =>
      $composableBuilder(column: $table.gstScheme, builder: (column) => column);

  GeneratedColumn<bool> get interState => $composableBuilder(column: $table.interState, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get billDiscount =>
      $composableBuilder(column: $table.billDiscount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get charges =>
      $composableBuilder(column: $table.charges, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get payable =>
      $composableBuilder(column: $table.payable, builder: (column) => column);

  GeneratedColumn<String> get notes => $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get reversed => $composableBuilder(column: $table.reversed, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get irn => $composableBuilder(column: $table.irn, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational?, String> get eInvoiceTotal =>
      $composableBuilder(column: $table.eInvoiceTotal, builder: (column) => column);

  $$SuppliersTableAnnotationComposer get supplierId {
    final $$SuppliersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplierId,
      referencedTable: $db.suppliers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SuppliersTableAnnotationComposer(
            $db: $db,
            $table: $db.suppliers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> purchaseBillLinesRefs<T extends Object>(
    Expression<T> Function($$PurchaseBillLinesTableAnnotationComposer a) f,
  ) {
    final $$PurchaseBillLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.purchaseBillLines,
      getReferencedColumn: (t) => t.billId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.purchaseBillLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> purchaseChargesRefs<T extends Object>(
    Expression<T> Function($$PurchaseChargesTableAnnotationComposer a) f,
  ) {
    final $$PurchaseChargesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.purchaseCharges,
      getReferencedColumn: (t) => t.billId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseChargesTableAnnotationComposer(
            $db: $db,
            $table: $db.purchaseCharges,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> debitNotesRefs<T extends Object>(Expression<T> Function($$DebitNotesTableAnnotationComposer a) f) {
    final $$DebitNotesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitNotes,
      getReferencedColumn: (t) => t.billId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNotesTableAnnotationComposer(
            $db: $db,
            $table: $db.debitNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> supplierPaymentsRefs<T extends Object>(
    Expression<T> Function($$SupplierPaymentsTableAnnotationComposer a) f,
  ) {
    final $$SupplierPaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.supplierPayments,
      getReferencedColumn: (t) => t.billId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SupplierPaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.supplierPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PurchaseBillsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PurchaseBillsTable,
          PurchaseBillRow,
          $$PurchaseBillsTableFilterComposer,
          $$PurchaseBillsTableOrderingComposer,
          $$PurchaseBillsTableAnnotationComposer,
          $$PurchaseBillsTableCreateCompanionBuilder,
          $$PurchaseBillsTableUpdateCompanionBuilder,
          (PurchaseBillRow, $$PurchaseBillsTableReferences),
          PurchaseBillRow,
          PrefetchHooks Function({
            bool supplierId,
            bool purchaseBillLinesRefs,
            bool purchaseChargesRefs,
            bool debitNotesRefs,
            bool supplierPaymentsRefs,
          })
        > {
  $$PurchaseBillsTableTableManager(_$AppDatabase db, $PurchaseBillsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PurchaseBillsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PurchaseBillsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PurchaseBillsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> supplierId = const Value.absent(),
                Value<String> billNo = const Value.absent(),
                Value<DateTime> billDate = const Value.absent(),
                Value<GstScheme> gstScheme = const Value.absent(),
                Value<bool> interState = const Value.absent(),
                Value<Rational> billDiscount = const Value.absent(),
                Value<Rational> taxable = const Value.absent(),
                Value<Rational> gst = const Value.absent(),
                Value<Rational> charges = const Value.absent(),
                Value<Rational> payable = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<bool> reversed = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> irn = const Value.absent(),
                Value<Rational?> eInvoiceTotal = const Value.absent(),
              }) => PurchaseBillsCompanion(
                id: id,
                supplierId: supplierId,
                billNo: billNo,
                billDate: billDate,
                gstScheme: gstScheme,
                interState: interState,
                billDiscount: billDiscount,
                taxable: taxable,
                gst: gst,
                charges: charges,
                payable: payable,
                notes: notes,
                reversed: reversed,
                createdAt: createdAt,
                irn: irn,
                eInvoiceTotal: eInvoiceTotal,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> supplierId = const Value.absent(),
                Value<String> billNo = const Value.absent(),
                required DateTime billDate,
                required GstScheme gstScheme,
                Value<bool> interState = const Value.absent(),
                Value<Rational> billDiscount = const Value.absent(),
                required Rational taxable,
                required Rational gst,
                required Rational charges,
                required Rational payable,
                Value<String> notes = const Value.absent(),
                Value<bool> reversed = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> irn = const Value.absent(),
                Value<Rational?> eInvoiceTotal = const Value.absent(),
              }) => PurchaseBillsCompanion.insert(
                id: id,
                supplierId: supplierId,
                billNo: billNo,
                billDate: billDate,
                gstScheme: gstScheme,
                interState: interState,
                billDiscount: billDiscount,
                taxable: taxable,
                gst: gst,
                charges: charges,
                payable: payable,
                notes: notes,
                reversed: reversed,
                createdAt: createdAt,
                irn: irn,
                eInvoiceTotal: eInvoiceTotal,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PurchaseBillsTable, PurchaseBillRow>(table),
                  $$PurchaseBillsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                supplierId = false,
                purchaseBillLinesRefs = false,
                purchaseChargesRefs = false,
                debitNotesRefs = false,
                supplierPaymentsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (purchaseBillLinesRefs) db.purchaseBillLines,
                    if (purchaseChargesRefs) db.purchaseCharges,
                    if (debitNotesRefs) db.debitNotes,
                    if (supplierPaymentsRefs) db.supplierPayments,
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
                        if (supplierId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.supplierId,
                            referencedTable: $$PurchaseBillsTableReferences._supplierIdTable(db),
                            referencedColumn: $$PurchaseBillsTableReferences._supplierIdTable(db).id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (purchaseBillLinesRefs)
                        await $_getPrefetchedDataByColumns<
                          PurchaseBillRow,
                          $PurchaseBillsTable,
                          PurchaseLineRow,
                          $PurchaseBillLinesTable
                        >(
                          currentTable: table,
                          referencedTable: $$PurchaseBillsTableReferences._purchaseBillLinesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PurchaseBillsTableReferences(db, table, p0).purchaseBillLinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'bill_id',
                          typedResults: items,
                        ),
                      if (purchaseChargesRefs)
                        await $_getPrefetchedDataByColumns<
                          PurchaseBillRow,
                          $PurchaseBillsTable,
                          PurchaseChargeRow,
                          $PurchaseChargesTable
                        >(
                          currentTable: table,
                          referencedTable: $$PurchaseBillsTableReferences._purchaseChargesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PurchaseBillsTableReferences(db, table, p0).purchaseChargesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'bill_id',
                          typedResults: items,
                        ),
                      if (debitNotesRefs)
                        await $_getPrefetchedDataByColumns<
                          PurchaseBillRow,
                          $PurchaseBillsTable,
                          DebitNoteRow,
                          $DebitNotesTable
                        >(
                          currentTable: table,
                          referencedTable: $$PurchaseBillsTableReferences._debitNotesRefsTable(db),
                          managerFromTypedResult: (p0) => $$PurchaseBillsTableReferences(db, table, p0).debitNotesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'bill_id',
                          typedResults: items,
                        ),
                      if (supplierPaymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          PurchaseBillRow,
                          $PurchaseBillsTable,
                          SupplierPaymentRow,
                          $SupplierPaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PurchaseBillsTableReferences._supplierPaymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PurchaseBillsTableReferences(db, table, p0).supplierPaymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'bill_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PurchaseBillsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PurchaseBillsTable,
      PurchaseBillRow,
      $$PurchaseBillsTableFilterComposer,
      $$PurchaseBillsTableOrderingComposer,
      $$PurchaseBillsTableAnnotationComposer,
      $$PurchaseBillsTableCreateCompanionBuilder,
      $$PurchaseBillsTableUpdateCompanionBuilder,
      (PurchaseBillRow, $$PurchaseBillsTableReferences),
      PurchaseBillRow,
      PrefetchHooks Function({
        bool supplierId,
        bool purchaseBillLinesRefs,
        bool purchaseChargesRefs,
        bool debitNotesRefs,
        bool supplierPaymentsRefs,
      })
    >;
typedef $$PurchaseBillLinesTableCreateCompanionBuilder = PurchaseBillLinesCompanion Function({
  Value<int> id,
  required int billId,
  required int itemId,
  required Rational qty,
  required String unit,
  required Rational rate,
  Value<bool> rateIncludesTax,
  Value<Rational> lineDiscount,
  required Rational gstRate,
  Value<bool> itcEligible,
  required Rational taxable,
  required Rational gst,
  required Rational landedValue,
  required Rational stockQty,
  required String lotId,
});
typedef $$PurchaseBillLinesTableUpdateCompanionBuilder = PurchaseBillLinesCompanion Function({
  Value<int> id,
  Value<int> billId,
  Value<int> itemId,
  Value<Rational> qty,
  Value<String> unit,
  Value<Rational> rate,
  Value<bool> rateIncludesTax,
  Value<Rational> lineDiscount,
  Value<Rational> gstRate,
  Value<bool> itcEligible,
  Value<Rational> taxable,
  Value<Rational> gst,
  Value<Rational> landedValue,
  Value<Rational> stockQty,
  Value<String> lotId,
});

final class $$PurchaseBillLinesTableReferences
    extends BaseReferences<_$AppDatabase, $PurchaseBillLinesTable, PurchaseLineRow> {
  $$PurchaseBillLinesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PurchaseBillsTable _billIdTable(_$AppDatabase db) =>
      db.purchaseBills.createAlias('purchase_bill_lines__bill_id__purchase_bills__id');

  $$PurchaseBillsTableProcessedTableManager get billId {
    final $_column = $_itemColumn<int>('bill_id')!;

    final manager = $$PurchaseBillsTableTableManager($_db, $_db.purchaseBills).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_billIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $ItemsTable _itemIdTable(_$AppDatabase db) => db.items.createAlias('purchase_bill_lines__item_id__items__id');

  $$ItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<int>('item_id')!;

    final manager = $$ItemsTableTableManager($_db, $_db.items).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$DebitNoteLinesTable, List<DebitNoteLineRow>> _debitNoteLinesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.debitNoteLines,
        aliasName: 'purchase_bill_lines__id__debit_note_lines__bill_line_id',
      );

  $$DebitNoteLinesTableProcessedTableManager get debitNoteLinesRefs {
    final manager = $$DebitNoteLinesTableTableManager(
      $_db,
      $_db.debitNoteLines,
    ).filter((f) => f.billLineId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_debitNoteLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$PurchaseBillLinesTableFilterComposer extends Composer<_$AppDatabase, $PurchaseBillLinesTable> {
  $$PurchaseBillLinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get unit => $composableBuilder(column: $table.unit, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get rate =>
      $composableBuilder(column: $table.rate, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get rateIncludesTax =>
      $composableBuilder(column: $table.rateIncludesTax, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get lineDiscount =>
      $composableBuilder(column: $table.lineDiscount, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get gstRate =>
      $composableBuilder(column: $table.gstRate, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get itcEligible =>
      $composableBuilder(column: $table.itcEligible, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get landedValue =>
      $composableBuilder(column: $table.landedValue, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get lotId =>
      $composableBuilder(column: $table.lotId, builder: (column) => ColumnFilters(column));

  $$PurchaseBillsTableFilterComposer get billId {
    final $$PurchaseBillsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableFilterComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableFilterComposer get itemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> debitNoteLinesRefs(Expression<bool> Function($$DebitNoteLinesTableFilterComposer f) f) {
    final $$DebitNoteLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitNoteLines,
      getReferencedColumn: (t) => t.billLineId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNoteLinesTableFilterComposer(
            $db: $db,
            $table: $db.debitNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PurchaseBillLinesTableOrderingComposer extends Composer<_$AppDatabase, $PurchaseBillLinesTable> {
  $$PurchaseBillLinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rate =>
      $composableBuilder(column: $table.rate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get rateIncludesTax =>
      $composableBuilder(column: $table.rateIncludesTax, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lineDiscount =>
      $composableBuilder(column: $table.lineDiscount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gstRate =>
      $composableBuilder(column: $table.gstRate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get itcEligible =>
      $composableBuilder(column: $table.itcEligible, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get landedValue =>
      $composableBuilder(column: $table.landedValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lotId =>
      $composableBuilder(column: $table.lotId, builder: (column) => ColumnOrderings(column));

  $$PurchaseBillsTableOrderingComposer get billId {
    final $$PurchaseBillsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableOrderingComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableOrderingComposer get itemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PurchaseBillLinesTableAnnotationComposer extends Composer<_$AppDatabase, $PurchaseBillLinesTable> {
  $$PurchaseBillLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  GeneratedColumn<String> get unit => $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get rate =>
      $composableBuilder(column: $table.rate, builder: (column) => column);

  GeneratedColumn<bool> get rateIncludesTax =>
      $composableBuilder(column: $table.rateIncludesTax, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get lineDiscount =>
      $composableBuilder(column: $table.lineDiscount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get gstRate =>
      $composableBuilder(column: $table.gstRate, builder: (column) => column);

  GeneratedColumn<bool> get itcEligible => $composableBuilder(column: $table.itcEligible, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get landedValue =>
      $composableBuilder(column: $table.landedValue, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => column);

  GeneratedColumn<String> get lotId => $composableBuilder(column: $table.lotId, builder: (column) => column);

  $$PurchaseBillsTableAnnotationComposer get billId {
    final $$PurchaseBillsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableAnnotationComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableAnnotationComposer get itemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> debitNoteLinesRefs<T extends Object>(
    Expression<T> Function($$DebitNoteLinesTableAnnotationComposer a) f,
  ) {
    final $$DebitNoteLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitNoteLines,
      getReferencedColumn: (t) => t.billLineId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNoteLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.debitNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PurchaseBillLinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PurchaseBillLinesTable,
          PurchaseLineRow,
          $$PurchaseBillLinesTableFilterComposer,
          $$PurchaseBillLinesTableOrderingComposer,
          $$PurchaseBillLinesTableAnnotationComposer,
          $$PurchaseBillLinesTableCreateCompanionBuilder,
          $$PurchaseBillLinesTableUpdateCompanionBuilder,
          (PurchaseLineRow, $$PurchaseBillLinesTableReferences),
          PurchaseLineRow,
          PrefetchHooks Function({bool billId, bool itemId, bool debitNoteLinesRefs})
        > {
  $$PurchaseBillLinesTableTableManager(_$AppDatabase db, $PurchaseBillLinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PurchaseBillLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PurchaseBillLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PurchaseBillLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> billId = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<Rational> qty = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<Rational> rate = const Value.absent(),
                Value<bool> rateIncludesTax = const Value.absent(),
                Value<Rational> lineDiscount = const Value.absent(),
                Value<Rational> gstRate = const Value.absent(),
                Value<bool> itcEligible = const Value.absent(),
                Value<Rational> taxable = const Value.absent(),
                Value<Rational> gst = const Value.absent(),
                Value<Rational> landedValue = const Value.absent(),
                Value<Rational> stockQty = const Value.absent(),
                Value<String> lotId = const Value.absent(),
              }) => PurchaseBillLinesCompanion(
                id: id,
                billId: billId,
                itemId: itemId,
                qty: qty,
                unit: unit,
                rate: rate,
                rateIncludesTax: rateIncludesTax,
                lineDiscount: lineDiscount,
                gstRate: gstRate,
                itcEligible: itcEligible,
                taxable: taxable,
                gst: gst,
                landedValue: landedValue,
                stockQty: stockQty,
                lotId: lotId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int billId,
                required int itemId,
                required Rational qty,
                required String unit,
                required Rational rate,
                Value<bool> rateIncludesTax = const Value.absent(),
                Value<Rational> lineDiscount = const Value.absent(),
                required Rational gstRate,
                Value<bool> itcEligible = const Value.absent(),
                required Rational taxable,
                required Rational gst,
                required Rational landedValue,
                required Rational stockQty,
                required String lotId,
              }) => PurchaseBillLinesCompanion.insert(
                id: id,
                billId: billId,
                itemId: itemId,
                qty: qty,
                unit: unit,
                rate: rate,
                rateIncludesTax: rateIncludesTax,
                lineDiscount: lineDiscount,
                gstRate: gstRate,
                itcEligible: itcEligible,
                taxable: taxable,
                gst: gst,
                landedValue: landedValue,
                stockQty: stockQty,
                lotId: lotId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PurchaseBillLinesTable, PurchaseLineRow>(table),
                  $$PurchaseBillLinesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({billId = false, itemId = false, debitNoteLinesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (debitNoteLinesRefs) db.debitNoteLines],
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
                    if (billId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.billId,
                        referencedTable: $$PurchaseBillLinesTableReferences._billIdTable(db),
                        referencedColumn: $$PurchaseBillLinesTableReferences._billIdTable(db).id,
                      ) as T;
                    }
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $$PurchaseBillLinesTableReferences._itemIdTable(db),
                        referencedColumn: $$PurchaseBillLinesTableReferences._itemIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (debitNoteLinesRefs)
                    await $_getPrefetchedDataByColumns<
                      PurchaseLineRow,
                      $PurchaseBillLinesTable,
                      DebitNoteLineRow,
                      $DebitNoteLinesTable
                    >(
                      currentTable: table,
                      referencedTable: $$PurchaseBillLinesTableReferences._debitNoteLinesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$PurchaseBillLinesTableReferences(db, table, p0).debitNoteLinesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'bill_line_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PurchaseBillLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PurchaseBillLinesTable,
      PurchaseLineRow,
      $$PurchaseBillLinesTableFilterComposer,
      $$PurchaseBillLinesTableOrderingComposer,
      $$PurchaseBillLinesTableAnnotationComposer,
      $$PurchaseBillLinesTableCreateCompanionBuilder,
      $$PurchaseBillLinesTableUpdateCompanionBuilder,
      (PurchaseLineRow, $$PurchaseBillLinesTableReferences),
      PurchaseLineRow,
      PrefetchHooks Function({bool billId, bool itemId, bool debitNoteLinesRefs})
    >;
typedef $$PurchaseChargesTableCreateCompanionBuilder = PurchaseChargesCompanion Function({
  Value<int> id,
  required int billId,
  required String name,
  required Rational amount,
});
typedef $$PurchaseChargesTableUpdateCompanionBuilder = PurchaseChargesCompanion Function({
  Value<int> id,
  Value<int> billId,
  Value<String> name,
  Value<Rational> amount,
});

final class $$PurchaseChargesTableReferences
    extends BaseReferences<_$AppDatabase, $PurchaseChargesTable, PurchaseChargeRow> {
  $$PurchaseChargesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PurchaseBillsTable _billIdTable(_$AppDatabase db) =>
      db.purchaseBills.createAlias('purchase_charges__bill_id__purchase_bills__id');

  $$PurchaseBillsTableProcessedTableManager get billId {
    final $_column = $_itemColumn<int>('bill_id')!;

    final manager = $$PurchaseBillsTableTableManager($_db, $_db.purchaseBills).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_billIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PurchaseChargesTableFilterComposer extends Composer<_$AppDatabase, $PurchaseChargesTable> {
  $$PurchaseChargesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$PurchaseBillsTableFilterComposer get billId {
    final $$PurchaseBillsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableFilterComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PurchaseChargesTableOrderingComposer extends Composer<_$AppDatabase, $PurchaseChargesTable> {
  $$PurchaseChargesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  $$PurchaseBillsTableOrderingComposer get billId {
    final $$PurchaseBillsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableOrderingComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PurchaseChargesTableAnnotationComposer extends Composer<_$AppDatabase, $PurchaseChargesTable> {
  $$PurchaseChargesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  $$PurchaseBillsTableAnnotationComposer get billId {
    final $$PurchaseBillsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableAnnotationComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PurchaseChargesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PurchaseChargesTable,
          PurchaseChargeRow,
          $$PurchaseChargesTableFilterComposer,
          $$PurchaseChargesTableOrderingComposer,
          $$PurchaseChargesTableAnnotationComposer,
          $$PurchaseChargesTableCreateCompanionBuilder,
          $$PurchaseChargesTableUpdateCompanionBuilder,
          (PurchaseChargeRow, $$PurchaseChargesTableReferences),
          PurchaseChargeRow,
          PrefetchHooks Function({bool billId})
        > {
  $$PurchaseChargesTableTableManager(_$AppDatabase db, $PurchaseChargesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PurchaseChargesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PurchaseChargesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PurchaseChargesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> billId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<Rational> amount = const Value.absent(),
          }) => PurchaseChargesCompanion(id: id, billId: billId, name: name, amount: amount),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int billId,
            required String name,
            required Rational amount,
          }) => PurchaseChargesCompanion.insert(id: id, billId: billId, name: name, amount: amount),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PurchaseChargesTable, PurchaseChargeRow>(table),
                  $$PurchaseChargesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({billId = false}) {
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
                    if (billId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.billId,
                        referencedTable: $$PurchaseChargesTableReferences._billIdTable(db),
                        referencedColumn: $$PurchaseChargesTableReferences._billIdTable(db).id,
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

typedef $$PurchaseChargesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PurchaseChargesTable,
      PurchaseChargeRow,
      $$PurchaseChargesTableFilterComposer,
      $$PurchaseChargesTableOrderingComposer,
      $$PurchaseChargesTableAnnotationComposer,
      $$PurchaseChargesTableCreateCompanionBuilder,
      $$PurchaseChargesTableUpdateCompanionBuilder,
      (PurchaseChargeRow, $$PurchaseChargesTableReferences),
      PurchaseChargeRow,
      PrefetchHooks Function({bool billId})
    >;
typedef $$LotsTableCreateCompanionBuilder = LotsCompanion Function({
  required String id,
  required int itemId,
  required DateTime receivedAt,
  Value<DateTime?> expiry,
  Value<String> batchNo,
  Value<DateTime?> mfgDate,
  Value<int> rowid,
});
typedef $$LotsTableUpdateCompanionBuilder = LotsCompanion Function({
  Value<String> id,
  Value<int> itemId,
  Value<DateTime> receivedAt,
  Value<DateTime?> expiry,
  Value<String> batchNo,
  Value<DateTime?> mfgDate,
  Value<int> rowid,
});

final class $$LotsTableReferences extends BaseReferences<_$AppDatabase, $LotsTable, LotRow> {
  $$LotsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ItemsTable _itemIdTable(_$AppDatabase db) => db.items.createAlias('lots__item_id__items__id');

  $$ItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<int>('item_id')!;

    final manager = $$ItemsTableTableManager($_db, $_db.items).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$LotsTableFilterComposer extends Composer<_$AppDatabase, $LotsTable> {
  $$LotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get expiry =>
      $composableBuilder(column: $table.expiry, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get batchNo =>
      $composableBuilder(column: $table.batchNo, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get mfgDate =>
      $composableBuilder(column: $table.mfgDate, builder: (column) => ColumnFilters(column));

  $$ItemsTableFilterComposer get itemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LotsTableOrderingComposer extends Composer<_$AppDatabase, $LotsTable> {
  $$LotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get expiry =>
      $composableBuilder(column: $table.expiry, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get batchNo =>
      $composableBuilder(column: $table.batchNo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get mfgDate =>
      $composableBuilder(column: $table.mfgDate, builder: (column) => ColumnOrderings(column));

  $$ItemsTableOrderingComposer get itemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LotsTableAnnotationComposer extends Composer<_$AppDatabase, $LotsTable> {
  $$LotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get receivedAt =>
      $composableBuilder(column: $table.receivedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get expiry => $composableBuilder(column: $table.expiry, builder: (column) => column);

  GeneratedColumn<String> get batchNo => $composableBuilder(column: $table.batchNo, builder: (column) => column);

  GeneratedColumn<DateTime> get mfgDate => $composableBuilder(column: $table.mfgDate, builder: (column) => column);

  $$ItemsTableAnnotationComposer get itemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LotsTable,
          LotRow,
          $$LotsTableFilterComposer,
          $$LotsTableOrderingComposer,
          $$LotsTableAnnotationComposer,
          $$LotsTableCreateCompanionBuilder,
          $$LotsTableUpdateCompanionBuilder,
          (LotRow, $$LotsTableReferences),
          LotRow,
          PrefetchHooks Function({bool itemId})
        > {
  $$LotsTableTableManager(_$AppDatabase db, $LotsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<DateTime> receivedAt = const Value.absent(),
                Value<DateTime?> expiry = const Value.absent(),
                Value<String> batchNo = const Value.absent(),
                Value<DateTime?> mfgDate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LotsCompanion(
                id: id,
                itemId: itemId,
                receivedAt: receivedAt,
                expiry: expiry,
                batchNo: batchNo,
                mfgDate: mfgDate,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int itemId,
                required DateTime receivedAt,
                Value<DateTime?> expiry = const Value.absent(),
                Value<String> batchNo = const Value.absent(),
                Value<DateTime?> mfgDate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LotsCompanion.insert(
                id: id,
                itemId: itemId,
                receivedAt: receivedAt,
                expiry: expiry,
                batchNo: batchNo,
                mfgDate: mfgDate,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable<$LotsTable, LotRow>(table), $$LotsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({itemId = false}) {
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
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $$LotsTableReferences._itemIdTable(db),
                        referencedColumn: $$LotsTableReferences._itemIdTable(db).id,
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

typedef $$LotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LotsTable,
      LotRow,
      $$LotsTableFilterComposer,
      $$LotsTableOrderingComposer,
      $$LotsTableAnnotationComposer,
      $$LotsTableCreateCompanionBuilder,
      $$LotsTableUpdateCompanionBuilder,
      (LotRow, $$LotsTableReferences),
      LotRow,
      PrefetchHooks Function({bool itemId})
    >;
typedef $$StockMovementsTableCreateCompanionBuilder = StockMovementsCompanion Function({
  Value<int> id,
  required int itemId,
  Value<String?> lotId,
  required MovementType type,
  required Rational qty,
  required Rational value,
  required DateTime at,
  Value<String?> ref,
  Value<String> note,
  Value<bool> estimated,
  Value<int?> reverses,
});
typedef $$StockMovementsTableUpdateCompanionBuilder = StockMovementsCompanion Function({
  Value<int> id,
  Value<int> itemId,
  Value<String?> lotId,
  Value<MovementType> type,
  Value<Rational> qty,
  Value<Rational> value,
  Value<DateTime> at,
  Value<String?> ref,
  Value<String> note,
  Value<bool> estimated,
  Value<int?> reverses,
});

final class $$StockMovementsTableReferences extends BaseReferences<_$AppDatabase, $StockMovementsTable, MovementRow> {
  $$StockMovementsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ItemsTable _itemIdTable(_$AppDatabase db) => db.items.createAlias('stock_movements__item_id__items__id');

  $$ItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<int>('item_id')!;

    final manager = $$ItemsTableTableManager($_db, $_db.items).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$StockMovementsTableFilterComposer extends Composer<_$AppDatabase, $StockMovementsTable> {
  $$StockMovementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lotId =>
      $composableBuilder(column: $table.lotId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<MovementType, MovementType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ref => $composableBuilder(column: $table.ref, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get estimated =>
      $composableBuilder(column: $table.estimated, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reverses =>
      $composableBuilder(column: $table.reverses, builder: (column) => ColumnFilters(column));

  $$ItemsTableFilterComposer get itemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockMovementsTableOrderingComposer extends Composer<_$AppDatabase, $StockMovementsTable> {
  $$StockMovementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lotId =>
      $composableBuilder(column: $table.lotId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ref =>
      $composableBuilder(column: $table.ref, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get estimated =>
      $composableBuilder(column: $table.estimated, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reverses =>
      $composableBuilder(column: $table.reverses, builder: (column) => ColumnOrderings(column));

  $$ItemsTableOrderingComposer get itemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockMovementsTableAnnotationComposer extends Composer<_$AppDatabase, $StockMovementsTable> {
  $$StockMovementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get lotId => $composableBuilder(column: $table.lotId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MovementType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get ref => $composableBuilder(column: $table.ref, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get estimated => $composableBuilder(column: $table.estimated, builder: (column) => column);

  GeneratedColumn<int> get reverses => $composableBuilder(column: $table.reverses, builder: (column) => column);

  $$ItemsTableAnnotationComposer get itemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockMovementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StockMovementsTable,
          MovementRow,
          $$StockMovementsTableFilterComposer,
          $$StockMovementsTableOrderingComposer,
          $$StockMovementsTableAnnotationComposer,
          $$StockMovementsTableCreateCompanionBuilder,
          $$StockMovementsTableUpdateCompanionBuilder,
          (MovementRow, $$StockMovementsTableReferences),
          MovementRow,
          PrefetchHooks Function({bool itemId})
        > {
  $$StockMovementsTableTableManager(_$AppDatabase db, $StockMovementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$StockMovementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$StockMovementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$StockMovementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<String?> lotId = const Value.absent(),
                Value<MovementType> type = const Value.absent(),
                Value<Rational> qty = const Value.absent(),
                Value<Rational> value = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<String?> ref = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<bool> estimated = const Value.absent(),
                Value<int?> reverses = const Value.absent(),
              }) => StockMovementsCompanion(
                id: id,
                itemId: itemId,
                lotId: lotId,
                type: type,
                qty: qty,
                value: value,
                at: at,
                ref: ref,
                note: note,
                estimated: estimated,
                reverses: reverses,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int itemId,
                Value<String?> lotId = const Value.absent(),
                required MovementType type,
                required Rational qty,
                required Rational value,
                required DateTime at,
                Value<String?> ref = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<bool> estimated = const Value.absent(),
                Value<int?> reverses = const Value.absent(),
              }) => StockMovementsCompanion.insert(
                id: id,
                itemId: itemId,
                lotId: lotId,
                type: type,
                qty: qty,
                value: value,
                at: at,
                ref: ref,
                note: note,
                estimated: estimated,
                reverses: reverses,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StockMovementsTable, MovementRow>(table),
                  $$StockMovementsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false}) {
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
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $$StockMovementsTableReferences._itemIdTable(db),
                        referencedColumn: $$StockMovementsTableReferences._itemIdTable(db).id,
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

typedef $$StockMovementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StockMovementsTable,
      MovementRow,
      $$StockMovementsTableFilterComposer,
      $$StockMovementsTableOrderingComposer,
      $$StockMovementsTableAnnotationComposer,
      $$StockMovementsTableCreateCompanionBuilder,
      $$StockMovementsTableUpdateCompanionBuilder,
      (MovementRow, $$StockMovementsTableReferences),
      MovementRow,
      PrefetchHooks Function({bool itemId})
    >;
typedef $$ProductionRunsTableCreateCompanionBuilder = ProductionRunsCompanion Function({
  Value<int> id,
  Value<int?> formulaId,
  required int outputItemId,
  required DateTime runDate,
  required Rational batches,
  required Rational outputQty,
  required String outputUnit,
  required Rational outputStockQty,
  required Rational plannedStockQty,
  required Rational materialCost,
  required Rational directCost,
  required Rational totalCost,
  required Rational standardUnitCost,
  required String lotId,
  Value<int?> parentRunId,
  Value<String> notes,
  Value<bool> reversed,
  Value<DateTime> createdAt,
});
typedef $$ProductionRunsTableUpdateCompanionBuilder = ProductionRunsCompanion Function({
  Value<int> id,
  Value<int?> formulaId,
  Value<int> outputItemId,
  Value<DateTime> runDate,
  Value<Rational> batches,
  Value<Rational> outputQty,
  Value<String> outputUnit,
  Value<Rational> outputStockQty,
  Value<Rational> plannedStockQty,
  Value<Rational> materialCost,
  Value<Rational> directCost,
  Value<Rational> totalCost,
  Value<Rational> standardUnitCost,
  Value<String> lotId,
  Value<int?> parentRunId,
  Value<String> notes,
  Value<bool> reversed,
  Value<DateTime> createdAt,
});

final class $$ProductionRunsTableReferences extends BaseReferences<_$AppDatabase, $ProductionRunsTable, RunRow> {
  $$ProductionRunsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ItemsTable _outputItemIdTable(_$AppDatabase db) =>
      db.items.createAlias('production_runs__output_item_id__items__id');

  $$ItemsTableProcessedTableManager get outputItemId {
    final $_column = $_itemColumn<int>('output_item_id')!;

    final manager = $$ItemsTableTableManager($_db, $_db.items).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_outputItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$ProductionRunLinesTable, List<RunLineRow>> _productionRunLinesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.productionRunLines,
    aliasName: 'production_runs__id__production_run_lines__run_id',
  );

  $$ProductionRunLinesTableProcessedTableManager get productionRunLinesRefs {
    final manager = $$ProductionRunLinesTableTableManager(
      $_db,
      $_db.productionRunLines,
    ).filter((f) => f.runId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_productionRunLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ProductionRunsTableFilterComposer extends Composer<_$AppDatabase, $ProductionRunsTable> {
  $$ProductionRunsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get formulaId =>
      $composableBuilder(column: $table.formulaId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get runDate =>
      $composableBuilder(column: $table.runDate, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get batches =>
      $composableBuilder(column: $table.batches, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get outputQty =>
      $composableBuilder(column: $table.outputQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get outputUnit =>
      $composableBuilder(column: $table.outputUnit, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get outputStockQty =>
      $composableBuilder(column: $table.outputStockQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get plannedStockQty =>
      $composableBuilder(column: $table.plannedStockQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get materialCost =>
      $composableBuilder(column: $table.materialCost, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get directCost =>
      $composableBuilder(column: $table.directCost, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get totalCost =>
      $composableBuilder(column: $table.totalCost, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get standardUnitCost =>
      $composableBuilder(column: $table.standardUnitCost, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get lotId =>
      $composableBuilder(column: $table.lotId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get parentRunId =>
      $composableBuilder(column: $table.parentRunId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get reversed =>
      $composableBuilder(column: $table.reversed, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$ItemsTableFilterComposer get outputItemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outputItemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> productionRunLinesRefs(Expression<bool> Function($$ProductionRunLinesTableFilterComposer f) f) {
    final $$ProductionRunLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productionRunLines,
      getReferencedColumn: (t) => t.runId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProductionRunLinesTableFilterComposer(
            $db: $db,
            $table: $db.productionRunLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProductionRunsTableOrderingComposer extends Composer<_$AppDatabase, $ProductionRunsTable> {
  $$ProductionRunsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get formulaId =>
      $composableBuilder(column: $table.formulaId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get runDate =>
      $composableBuilder(column: $table.runDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get batches =>
      $composableBuilder(column: $table.batches, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get outputQty =>
      $composableBuilder(column: $table.outputQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get outputUnit =>
      $composableBuilder(column: $table.outputUnit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get outputStockQty =>
      $composableBuilder(column: $table.outputStockQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get plannedStockQty =>
      $composableBuilder(column: $table.plannedStockQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get materialCost =>
      $composableBuilder(column: $table.materialCost, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get directCost =>
      $composableBuilder(column: $table.directCost, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get totalCost =>
      $composableBuilder(column: $table.totalCost, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get standardUnitCost =>
      $composableBuilder(column: $table.standardUnitCost, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lotId =>
      $composableBuilder(column: $table.lotId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get parentRunId =>
      $composableBuilder(column: $table.parentRunId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get reversed =>
      $composableBuilder(column: $table.reversed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$ItemsTableOrderingComposer get outputItemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outputItemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductionRunsTableAnnotationComposer extends Composer<_$AppDatabase, $ProductionRunsTable> {
  $$ProductionRunsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get formulaId => $composableBuilder(column: $table.formulaId, builder: (column) => column);

  GeneratedColumn<DateTime> get runDate => $composableBuilder(column: $table.runDate, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get batches =>
      $composableBuilder(column: $table.batches, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get outputQty =>
      $composableBuilder(column: $table.outputQty, builder: (column) => column);

  GeneratedColumn<String> get outputUnit => $composableBuilder(column: $table.outputUnit, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get outputStockQty =>
      $composableBuilder(column: $table.outputStockQty, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get plannedStockQty =>
      $composableBuilder(column: $table.plannedStockQty, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get materialCost =>
      $composableBuilder(column: $table.materialCost, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get directCost =>
      $composableBuilder(column: $table.directCost, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get totalCost =>
      $composableBuilder(column: $table.totalCost, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get standardUnitCost =>
      $composableBuilder(column: $table.standardUnitCost, builder: (column) => column);

  GeneratedColumn<String> get lotId => $composableBuilder(column: $table.lotId, builder: (column) => column);

  GeneratedColumn<int> get parentRunId => $composableBuilder(column: $table.parentRunId, builder: (column) => column);

  GeneratedColumn<String> get notes => $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get reversed => $composableBuilder(column: $table.reversed, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ItemsTableAnnotationComposer get outputItemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outputItemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> productionRunLinesRefs<T extends Object>(
    Expression<T> Function($$ProductionRunLinesTableAnnotationComposer a) f,
  ) {
    final $$ProductionRunLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productionRunLines,
      getReferencedColumn: (t) => t.runId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProductionRunLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.productionRunLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProductionRunsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductionRunsTable,
          RunRow,
          $$ProductionRunsTableFilterComposer,
          $$ProductionRunsTableOrderingComposer,
          $$ProductionRunsTableAnnotationComposer,
          $$ProductionRunsTableCreateCompanionBuilder,
          $$ProductionRunsTableUpdateCompanionBuilder,
          (RunRow, $$ProductionRunsTableReferences),
          RunRow,
          PrefetchHooks Function({bool outputItemId, bool productionRunLinesRefs})
        > {
  $$ProductionRunsTableTableManager(_$AppDatabase db, $ProductionRunsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ProductionRunsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ProductionRunsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ProductionRunsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> formulaId = const Value.absent(),
                Value<int> outputItemId = const Value.absent(),
                Value<DateTime> runDate = const Value.absent(),
                Value<Rational> batches = const Value.absent(),
                Value<Rational> outputQty = const Value.absent(),
                Value<String> outputUnit = const Value.absent(),
                Value<Rational> outputStockQty = const Value.absent(),
                Value<Rational> plannedStockQty = const Value.absent(),
                Value<Rational> materialCost = const Value.absent(),
                Value<Rational> directCost = const Value.absent(),
                Value<Rational> totalCost = const Value.absent(),
                Value<Rational> standardUnitCost = const Value.absent(),
                Value<String> lotId = const Value.absent(),
                Value<int?> parentRunId = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<bool> reversed = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ProductionRunsCompanion(
                id: id,
                formulaId: formulaId,
                outputItemId: outputItemId,
                runDate: runDate,
                batches: batches,
                outputQty: outputQty,
                outputUnit: outputUnit,
                outputStockQty: outputStockQty,
                plannedStockQty: plannedStockQty,
                materialCost: materialCost,
                directCost: directCost,
                totalCost: totalCost,
                standardUnitCost: standardUnitCost,
                lotId: lotId,
                parentRunId: parentRunId,
                notes: notes,
                reversed: reversed,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> formulaId = const Value.absent(),
                required int outputItemId,
                required DateTime runDate,
                required Rational batches,
                required Rational outputQty,
                required String outputUnit,
                required Rational outputStockQty,
                required Rational plannedStockQty,
                required Rational materialCost,
                required Rational directCost,
                required Rational totalCost,
                required Rational standardUnitCost,
                required String lotId,
                Value<int?> parentRunId = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<bool> reversed = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ProductionRunsCompanion.insert(
                id: id,
                formulaId: formulaId,
                outputItemId: outputItemId,
                runDate: runDate,
                batches: batches,
                outputQty: outputQty,
                outputUnit: outputUnit,
                outputStockQty: outputStockQty,
                plannedStockQty: plannedStockQty,
                materialCost: materialCost,
                directCost: directCost,
                totalCost: totalCost,
                standardUnitCost: standardUnitCost,
                lotId: lotId,
                parentRunId: parentRunId,
                notes: notes,
                reversed: reversed,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable<$ProductionRunsTable, RunRow>(table), $$ProductionRunsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({outputItemId = false, productionRunLinesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (productionRunLinesRefs) db.productionRunLines],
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
                    if (outputItemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.outputItemId,
                        referencedTable: $$ProductionRunsTableReferences._outputItemIdTable(db),
                        referencedColumn: $$ProductionRunsTableReferences._outputItemIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (productionRunLinesRefs)
                    await $_getPrefetchedDataByColumns<
                      RunRow,
                      $ProductionRunsTable,
                      RunLineRow,
                      $ProductionRunLinesTable
                    >(
                      currentTable: table,
                      referencedTable: $$ProductionRunsTableReferences._productionRunLinesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ProductionRunsTableReferences(db, table, p0).productionRunLinesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'run_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ProductionRunsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductionRunsTable,
      RunRow,
      $$ProductionRunsTableFilterComposer,
      $$ProductionRunsTableOrderingComposer,
      $$ProductionRunsTableAnnotationComposer,
      $$ProductionRunsTableCreateCompanionBuilder,
      $$ProductionRunsTableUpdateCompanionBuilder,
      (RunRow, $$ProductionRunsTableReferences),
      RunRow,
      PrefetchHooks Function({bool outputItemId, bool productionRunLinesRefs})
    >;
typedef $$ProductionRunLinesTableCreateCompanionBuilder = ProductionRunLinesCompanion Function({
  Value<int> id,
  required int runId,
  required int itemId,
  required Rational plannedQty,
  required Rational actualQty,
  required Rational plannedUnitCost,
  required Rational actualCost,
});
typedef $$ProductionRunLinesTableUpdateCompanionBuilder = ProductionRunLinesCompanion Function({
  Value<int> id,
  Value<int> runId,
  Value<int> itemId,
  Value<Rational> plannedQty,
  Value<Rational> actualQty,
  Value<Rational> plannedUnitCost,
  Value<Rational> actualCost,
});

final class $$ProductionRunLinesTableReferences
    extends BaseReferences<_$AppDatabase, $ProductionRunLinesTable, RunLineRow> {
  $$ProductionRunLinesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProductionRunsTable _runIdTable(_$AppDatabase db) =>
      db.productionRuns.createAlias('production_run_lines__run_id__production_runs__id');

  $$ProductionRunsTableProcessedTableManager get runId {
    final $_column = $_itemColumn<int>('run_id')!;

    final manager = $$ProductionRunsTableTableManager(
      $_db,
      $_db.productionRuns,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_runIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $ItemsTable _itemIdTable(_$AppDatabase db) => db.items.createAlias('production_run_lines__item_id__items__id');

  $$ItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<int>('item_id')!;

    final manager = $$ItemsTableTableManager($_db, $_db.items).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ProductionRunLinesTableFilterComposer extends Composer<_$AppDatabase, $ProductionRunLinesTable> {
  $$ProductionRunLinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get plannedQty =>
      $composableBuilder(column: $table.plannedQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get actualQty =>
      $composableBuilder(column: $table.actualQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get plannedUnitCost =>
      $composableBuilder(column: $table.plannedUnitCost, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get actualCost =>
      $composableBuilder(column: $table.actualCost, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$ProductionRunsTableFilterComposer get runId {
    final $$ProductionRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.productionRuns,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProductionRunsTableFilterComposer(
            $db: $db,
            $table: $db.productionRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableFilterComposer get itemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductionRunLinesTableOrderingComposer extends Composer<_$AppDatabase, $ProductionRunLinesTable> {
  $$ProductionRunLinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get plannedQty =>
      $composableBuilder(column: $table.plannedQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get actualQty =>
      $composableBuilder(column: $table.actualQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get plannedUnitCost =>
      $composableBuilder(column: $table.plannedUnitCost, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get actualCost =>
      $composableBuilder(column: $table.actualCost, builder: (column) => ColumnOrderings(column));

  $$ProductionRunsTableOrderingComposer get runId {
    final $$ProductionRunsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.productionRuns,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProductionRunsTableOrderingComposer(
            $db: $db,
            $table: $db.productionRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableOrderingComposer get itemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductionRunLinesTableAnnotationComposer extends Composer<_$AppDatabase, $ProductionRunLinesTable> {
  $$ProductionRunLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get plannedQty =>
      $composableBuilder(column: $table.plannedQty, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get actualQty =>
      $composableBuilder(column: $table.actualQty, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get plannedUnitCost =>
      $composableBuilder(column: $table.plannedUnitCost, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get actualCost =>
      $composableBuilder(column: $table.actualCost, builder: (column) => column);

  $$ProductionRunsTableAnnotationComposer get runId {
    final $$ProductionRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.productionRuns,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProductionRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.productionRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableAnnotationComposer get itemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductionRunLinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductionRunLinesTable,
          RunLineRow,
          $$ProductionRunLinesTableFilterComposer,
          $$ProductionRunLinesTableOrderingComposer,
          $$ProductionRunLinesTableAnnotationComposer,
          $$ProductionRunLinesTableCreateCompanionBuilder,
          $$ProductionRunLinesTableUpdateCompanionBuilder,
          (RunLineRow, $$ProductionRunLinesTableReferences),
          RunLineRow,
          PrefetchHooks Function({bool runId, bool itemId})
        > {
  $$ProductionRunLinesTableTableManager(_$AppDatabase db, $ProductionRunLinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ProductionRunLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ProductionRunLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ProductionRunLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> runId = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<Rational> plannedQty = const Value.absent(),
                Value<Rational> actualQty = const Value.absent(),
                Value<Rational> plannedUnitCost = const Value.absent(),
                Value<Rational> actualCost = const Value.absent(),
              }) => ProductionRunLinesCompanion(
                id: id,
                runId: runId,
                itemId: itemId,
                plannedQty: plannedQty,
                actualQty: actualQty,
                plannedUnitCost: plannedUnitCost,
                actualCost: actualCost,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int runId,
                required int itemId,
                required Rational plannedQty,
                required Rational actualQty,
                required Rational plannedUnitCost,
                required Rational actualCost,
              }) => ProductionRunLinesCompanion.insert(
                id: id,
                runId: runId,
                itemId: itemId,
                plannedQty: plannedQty,
                actualQty: actualQty,
                plannedUnitCost: plannedUnitCost,
                actualCost: actualCost,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductionRunLinesTable, RunLineRow>(table),
                  $$ProductionRunLinesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({runId = false, itemId = false}) {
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
                    if (runId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.runId,
                        referencedTable: $$ProductionRunLinesTableReferences._runIdTable(db),
                        referencedColumn: $$ProductionRunLinesTableReferences._runIdTable(db).id,
                      ) as T;
                    }
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $$ProductionRunLinesTableReferences._itemIdTable(db),
                        referencedColumn: $$ProductionRunLinesTableReferences._itemIdTable(db).id,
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

typedef $$ProductionRunLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductionRunLinesTable,
      RunLineRow,
      $$ProductionRunLinesTableFilterComposer,
      $$ProductionRunLinesTableOrderingComposer,
      $$ProductionRunLinesTableAnnotationComposer,
      $$ProductionRunLinesTableCreateCompanionBuilder,
      $$ProductionRunLinesTableUpdateCompanionBuilder,
      (RunLineRow, $$ProductionRunLinesTableReferences),
      RunLineRow,
      PrefetchHooks Function({bool runId, bool itemId})
    >;
typedef $$CustomersTableCreateCompanionBuilder = CustomersCompanion Function({
  Value<int> id,
  required String name,
  Value<String> phone,
  Value<String?> gstin,
  Value<String?> stateCode,
  Value<String> address,
  required CustomerType type,
  Value<String> notes,
  Value<bool> archived,
  Value<Rational> openingDue,
});
typedef $$CustomersTableUpdateCompanionBuilder = CustomersCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> phone,
  Value<String?> gstin,
  Value<String?> stateCode,
  Value<String> address,
  Value<CustomerType> type,
  Value<String> notes,
  Value<bool> archived,
  Value<Rational> openingDue,
});

final class $$CustomersTableReferences extends BaseReferences<_$AppDatabase, $CustomersTable, CustomerRow> {
  $$CustomersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SalesTable, List<SaleRow>> _salesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.sales, aliasName: 'customers__id__sales__customer_id');

  $$SalesTableProcessedTableManager get salesRefs {
    final manager = $$SalesTableTableManager(
      $_db,
      $_db.sales,
    ).filter((f) => f.customerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_salesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PaymentsTable, List<PaymentRow>> _paymentsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.payments, aliasName: 'customers__id__payments__customer_id');

  $$PaymentsTableProcessedTableManager get paymentsRefs {
    final manager = $$PaymentsTableTableManager(
      $_db,
      $_db.payments,
    ).filter((f) => f.customerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_paymentsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$CreditNotesTable, List<CreditNoteRow>> _creditNotesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.creditNotes, aliasName: 'customers__id__credit_notes__customer_id');

  $$CreditNotesTableProcessedTableManager get creditNotesRefs {
    final manager = $$CreditNotesTableTableManager(
      $_db,
      $_db.creditNotes,
    ).filter((f) => f.customerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_creditNotesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$CustomersTableFilterComposer extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gstin =>
      $composableBuilder(column: $table.gstin, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get stateCode =>
      $composableBuilder(column: $table.stateCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<CustomerType, CustomerType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get openingDue =>
      $composableBuilder(column: $table.openingDue, builder: (column) => ColumnWithTypeConverterFilters(column));

  Expression<bool> salesRefs(Expression<bool> Function($$SalesTableFilterComposer f) f) {
    final $$SalesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sales,
      getReferencedColumn: (t) => t.customerId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SalesTableFilterComposer(
            $db: $db,
            $table: $db.sales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> paymentsRefs(Expression<bool> Function($$PaymentsTableFilterComposer f) f) {
    final $$PaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.payments,
      getReferencedColumn: (t) => t.customerId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentsTableFilterComposer(
            $db: $db,
            $table: $db.payments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> creditNotesRefs(Expression<bool> Function($$CreditNotesTableFilterComposer f) f) {
    final $$CreditNotesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.creditNotes,
      getReferencedColumn: (t) => t.customerId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNotesTableFilterComposer(
            $db: $db,
            $table: $db.creditNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CustomersTableOrderingComposer extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gstin =>
      $composableBuilder(column: $table.gstin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stateCode =>
      $composableBuilder(column: $table.stateCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get openingDue =>
      $composableBuilder(column: $table.openingDue, builder: (column) => ColumnOrderings(column));
}

class $$CustomersTableAnnotationComposer extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get phone => $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get gstin => $composableBuilder(column: $table.gstin, builder: (column) => column);

  GeneratedColumn<String> get stateCode => $composableBuilder(column: $table.stateCode, builder: (column) => column);

  GeneratedColumn<String> get address => $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CustomerType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get notes => $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get archived => $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get openingDue =>
      $composableBuilder(column: $table.openingDue, builder: (column) => column);

  Expression<T> salesRefs<T extends Object>(Expression<T> Function($$SalesTableAnnotationComposer a) f) {
    final $$SalesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sales,
      getReferencedColumn: (t) => t.customerId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SalesTableAnnotationComposer(
            $db: $db,
            $table: $db.sales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> paymentsRefs<T extends Object>(Expression<T> Function($$PaymentsTableAnnotationComposer a) f) {
    final $$PaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.payments,
      getReferencedColumn: (t) => t.customerId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.payments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> creditNotesRefs<T extends Object>(Expression<T> Function($$CreditNotesTableAnnotationComposer a) f) {
    final $$CreditNotesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.creditNotes,
      getReferencedColumn: (t) => t.customerId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNotesTableAnnotationComposer(
            $db: $db,
            $table: $db.creditNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CustomersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomersTable,
          CustomerRow,
          $$CustomersTableFilterComposer,
          $$CustomersTableOrderingComposer,
          $$CustomersTableAnnotationComposer,
          $$CustomersTableCreateCompanionBuilder,
          $$CustomersTableUpdateCompanionBuilder,
          (CustomerRow, $$CustomersTableReferences),
          CustomerRow,
          PrefetchHooks Function({bool salesRefs, bool paymentsRefs, bool creditNotesRefs})
        > {
  $$CustomersTableTableManager(_$AppDatabase db, $CustomersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CustomersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CustomersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CustomersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String?> gstin = const Value.absent(),
                Value<String?> stateCode = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<CustomerType> type = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<Rational> openingDue = const Value.absent(),
              }) => CustomersCompanion(
                id: id,
                name: name,
                phone: phone,
                gstin: gstin,
                stateCode: stateCode,
                address: address,
                type: type,
                notes: notes,
                archived: archived,
                openingDue: openingDue,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> phone = const Value.absent(),
                Value<String?> gstin = const Value.absent(),
                Value<String?> stateCode = const Value.absent(),
                Value<String> address = const Value.absent(),
                required CustomerType type,
                Value<String> notes = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<Rational> openingDue = const Value.absent(),
              }) => CustomersCompanion.insert(
                id: id,
                name: name,
                phone: phone,
                gstin: gstin,
                stateCode: stateCode,
                address: address,
                type: type,
                notes: notes,
                archived: archived,
                openingDue: openingDue,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$CustomersTable, CustomerRow>(table), $$CustomersTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({salesRefs = false, paymentsRefs = false, creditNotesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (salesRefs) db.sales,
                if (paymentsRefs) db.payments,
                if (creditNotesRefs) db.creditNotes,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (salesRefs)
                    await $_getPrefetchedDataByColumns<CustomerRow, $CustomersTable, SaleRow, $SalesTable>(
                      currentTable: table,
                      referencedTable: $$CustomersTableReferences._salesRefsTable(db),
                      managerFromTypedResult: (p0) => $$CustomersTableReferences(db, table, p0).salesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'customer_id',
                      typedResults: items,
                    ),
                  if (paymentsRefs)
                    await $_getPrefetchedDataByColumns<CustomerRow, $CustomersTable, PaymentRow, $PaymentsTable>(
                      currentTable: table,
                      referencedTable: $$CustomersTableReferences._paymentsRefsTable(db),
                      managerFromTypedResult: (p0) => $$CustomersTableReferences(db, table, p0).paymentsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'customer_id',
                      typedResults: items,
                    ),
                  if (creditNotesRefs)
                    await $_getPrefetchedDataByColumns<CustomerRow, $CustomersTable, CreditNoteRow, $CreditNotesTable>(
                      currentTable: table,
                      referencedTable: $$CustomersTableReferences._creditNotesRefsTable(db),
                      managerFromTypedResult: (p0) => $$CustomersTableReferences(db, table, p0).creditNotesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'customer_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CustomersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomersTable,
      CustomerRow,
      $$CustomersTableFilterComposer,
      $$CustomersTableOrderingComposer,
      $$CustomersTableAnnotationComposer,
      $$CustomersTableCreateCompanionBuilder,
      $$CustomersTableUpdateCompanionBuilder,
      (CustomerRow, $$CustomersTableReferences),
      CustomerRow,
      PrefetchHooks Function({bool salesRefs, bool paymentsRefs, bool creditNotesRefs})
    >;
typedef $$SalesTableCreateCompanionBuilder = SalesCompanion Function({
  Value<int> id,
  required String invoiceNo,
  required DateTime date,
  Value<int?> customerId,
  Value<String> customerName,
  Value<String?> customerGstin,
  required String placeOfSupply,
  required bool interState,
  required SaleChannel channel,
  required Rational taxable,
  required Rational cgst,
  required Rational sgst,
  required Rational igst,
  required Rational roundOff,
  required Rational total,
  required Rational costOfGoods,
  Value<String> notes,
  Value<bool> cancelled,
  Value<DateTime> createdAt,
  Value<String> channelName,
  Value<Rational> commission,
});
typedef $$SalesTableUpdateCompanionBuilder = SalesCompanion Function({
  Value<int> id,
  Value<String> invoiceNo,
  Value<DateTime> date,
  Value<int?> customerId,
  Value<String> customerName,
  Value<String?> customerGstin,
  Value<String> placeOfSupply,
  Value<bool> interState,
  Value<SaleChannel> channel,
  Value<Rational> taxable,
  Value<Rational> cgst,
  Value<Rational> sgst,
  Value<Rational> igst,
  Value<Rational> roundOff,
  Value<Rational> total,
  Value<Rational> costOfGoods,
  Value<String> notes,
  Value<bool> cancelled,
  Value<DateTime> createdAt,
  Value<String> channelName,
  Value<Rational> commission,
});

final class $$SalesTableReferences extends BaseReferences<_$AppDatabase, $SalesTable, SaleRow> {
  $$SalesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CustomersTable _customerIdTable(_$AppDatabase db) =>
      db.customers.createAlias('sales__customer_id__customers__id');

  $$CustomersTableProcessedTableManager? get customerId {
    final $_column = $_itemColumn<int>('customer_id');
    if ($_column == null) return null;
    final manager = $$CustomersTableTableManager($_db, $_db.customers).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_customerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$SaleLinesTable, List<SaleLineRow>> _saleLinesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.saleLines, aliasName: 'sales__id__sale_lines__sale_id');

  $$SaleLinesTableProcessedTableManager get saleLinesRefs {
    final manager = $$SaleLinesTableTableManager(
      $_db,
      $_db.saleLines,
    ).filter((f) => f.saleId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_saleLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PaymentsTable, List<PaymentRow>> _paymentsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.payments, aliasName: 'sales__id__payments__sale_id');

  $$PaymentsTableProcessedTableManager get paymentsRefs {
    final manager = $$PaymentsTableTableManager(
      $_db,
      $_db.payments,
    ).filter((f) => f.saleId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_paymentsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$CreditNotesTable, List<CreditNoteRow>> _creditNotesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.creditNotes, aliasName: 'sales__id__credit_notes__sale_id');

  $$CreditNotesTableProcessedTableManager get creditNotesRefs {
    final manager = $$CreditNotesTableTableManager(
      $_db,
      $_db.creditNotes,
    ).filter((f) => f.saleId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_creditNotesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$SalesTableFilterComposer extends Composer<_$AppDatabase, $SalesTable> {
  $$SalesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get invoiceNo =>
      $composableBuilder(column: $table.invoiceNo, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerName =>
      $composableBuilder(column: $table.customerName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerGstin =>
      $composableBuilder(column: $table.customerGstin, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get placeOfSupply =>
      $composableBuilder(column: $table.placeOfSupply, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get interState =>
      $composableBuilder(column: $table.interState, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SaleChannel, SaleChannel, String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get roundOff =>
      $composableBuilder(column: $table.roundOff, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get costOfGoods =>
      $composableBuilder(column: $table.costOfGoods, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get cancelled =>
      $composableBuilder(column: $table.cancelled, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get channelName =>
      $composableBuilder(column: $table.channelName, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get commission =>
      $composableBuilder(column: $table.commission, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$CustomersTableFilterComposer get customerId {
    final $$CustomersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CustomersTableFilterComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> saleLinesRefs(Expression<bool> Function($$SaleLinesTableFilterComposer f) f) {
    final $$SaleLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.saleLines,
      getReferencedColumn: (t) => t.saleId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SaleLinesTableFilterComposer(
            $db: $db,
            $table: $db.saleLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> paymentsRefs(Expression<bool> Function($$PaymentsTableFilterComposer f) f) {
    final $$PaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.payments,
      getReferencedColumn: (t) => t.saleId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentsTableFilterComposer(
            $db: $db,
            $table: $db.payments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> creditNotesRefs(Expression<bool> Function($$CreditNotesTableFilterComposer f) f) {
    final $$CreditNotesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.creditNotes,
      getReferencedColumn: (t) => t.saleId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNotesTableFilterComposer(
            $db: $db,
            $table: $db.creditNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SalesTableOrderingComposer extends Composer<_$AppDatabase, $SalesTable> {
  $$SalesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get invoiceNo =>
      $composableBuilder(column: $table.invoiceNo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerName =>
      $composableBuilder(column: $table.customerName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerGstin =>
      $composableBuilder(column: $table.customerGstin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get placeOfSupply =>
      $composableBuilder(column: $table.placeOfSupply, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get interState =>
      $composableBuilder(column: $table.interState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get roundOff =>
      $composableBuilder(column: $table.roundOff, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get costOfGoods =>
      $composableBuilder(column: $table.costOfGoods, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get cancelled =>
      $composableBuilder(column: $table.cancelled, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get channelName =>
      $composableBuilder(column: $table.channelName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get commission =>
      $composableBuilder(column: $table.commission, builder: (column) => ColumnOrderings(column));

  $$CustomersTableOrderingComposer get customerId {
    final $$CustomersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CustomersTableOrderingComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SalesTableAnnotationComposer extends Composer<_$AppDatabase, $SalesTable> {
  $$SalesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get invoiceNo => $composableBuilder(column: $table.invoiceNo, builder: (column) => column);

  GeneratedColumn<DateTime> get date => $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get customerName =>
      $composableBuilder(column: $table.customerName, builder: (column) => column);

  GeneratedColumn<String> get customerGstin =>
      $composableBuilder(column: $table.customerGstin, builder: (column) => column);

  GeneratedColumn<String> get placeOfSupply =>
      $composableBuilder(column: $table.placeOfSupply, builder: (column) => column);

  GeneratedColumn<bool> get interState => $composableBuilder(column: $table.interState, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SaleChannel, String> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get roundOff =>
      $composableBuilder(column: $table.roundOff, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get costOfGoods =>
      $composableBuilder(column: $table.costOfGoods, builder: (column) => column);

  GeneratedColumn<String> get notes => $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get cancelled => $composableBuilder(column: $table.cancelled, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get channelName =>
      $composableBuilder(column: $table.channelName, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get commission =>
      $composableBuilder(column: $table.commission, builder: (column) => column);

  $$CustomersTableAnnotationComposer get customerId {
    final $$CustomersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CustomersTableAnnotationComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> saleLinesRefs<T extends Object>(Expression<T> Function($$SaleLinesTableAnnotationComposer a) f) {
    final $$SaleLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.saleLines,
      getReferencedColumn: (t) => t.saleId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SaleLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.saleLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> paymentsRefs<T extends Object>(Expression<T> Function($$PaymentsTableAnnotationComposer a) f) {
    final $$PaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.payments,
      getReferencedColumn: (t) => t.saleId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.payments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> creditNotesRefs<T extends Object>(Expression<T> Function($$CreditNotesTableAnnotationComposer a) f) {
    final $$CreditNotesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.creditNotes,
      getReferencedColumn: (t) => t.saleId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNotesTableAnnotationComposer(
            $db: $db,
            $table: $db.creditNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SalesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SalesTable,
          SaleRow,
          $$SalesTableFilterComposer,
          $$SalesTableOrderingComposer,
          $$SalesTableAnnotationComposer,
          $$SalesTableCreateCompanionBuilder,
          $$SalesTableUpdateCompanionBuilder,
          (SaleRow, $$SalesTableReferences),
          SaleRow,
          PrefetchHooks Function({bool customerId, bool saleLinesRefs, bool paymentsRefs, bool creditNotesRefs})
        > {
  $$SalesTableTableManager(_$AppDatabase db, $SalesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SalesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SalesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SalesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> invoiceNo = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<int?> customerId = const Value.absent(),
                Value<String> customerName = const Value.absent(),
                Value<String?> customerGstin = const Value.absent(),
                Value<String> placeOfSupply = const Value.absent(),
                Value<bool> interState = const Value.absent(),
                Value<SaleChannel> channel = const Value.absent(),
                Value<Rational> taxable = const Value.absent(),
                Value<Rational> cgst = const Value.absent(),
                Value<Rational> sgst = const Value.absent(),
                Value<Rational> igst = const Value.absent(),
                Value<Rational> roundOff = const Value.absent(),
                Value<Rational> total = const Value.absent(),
                Value<Rational> costOfGoods = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<bool> cancelled = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> channelName = const Value.absent(),
                Value<Rational> commission = const Value.absent(),
              }) => SalesCompanion(
                id: id,
                invoiceNo: invoiceNo,
                date: date,
                customerId: customerId,
                customerName: customerName,
                customerGstin: customerGstin,
                placeOfSupply: placeOfSupply,
                interState: interState,
                channel: channel,
                taxable: taxable,
                cgst: cgst,
                sgst: sgst,
                igst: igst,
                roundOff: roundOff,
                total: total,
                costOfGoods: costOfGoods,
                notes: notes,
                cancelled: cancelled,
                createdAt: createdAt,
                channelName: channelName,
                commission: commission,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String invoiceNo,
                required DateTime date,
                Value<int?> customerId = const Value.absent(),
                Value<String> customerName = const Value.absent(),
                Value<String?> customerGstin = const Value.absent(),
                required String placeOfSupply,
                required bool interState,
                required SaleChannel channel,
                required Rational taxable,
                required Rational cgst,
                required Rational sgst,
                required Rational igst,
                required Rational roundOff,
                required Rational total,
                required Rational costOfGoods,
                Value<String> notes = const Value.absent(),
                Value<bool> cancelled = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> channelName = const Value.absent(),
                Value<Rational> commission = const Value.absent(),
              }) => SalesCompanion.insert(
                id: id,
                invoiceNo: invoiceNo,
                date: date,
                customerId: customerId,
                customerName: customerName,
                customerGstin: customerGstin,
                placeOfSupply: placeOfSupply,
                interState: interState,
                channel: channel,
                taxable: taxable,
                cgst: cgst,
                sgst: sgst,
                igst: igst,
                roundOff: roundOff,
                total: total,
                costOfGoods: costOfGoods,
                notes: notes,
                cancelled: cancelled,
                createdAt: createdAt,
                channelName: channelName,
                commission: commission,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable<$SalesTable, SaleRow>(table), $$SalesTableReferences(db, table, e))).toList(),
          prefetchHooksCallback:
              ({customerId = false, saleLinesRefs = false, paymentsRefs = false, creditNotesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (saleLinesRefs) db.saleLines,
                    if (paymentsRefs) db.payments,
                    if (creditNotesRefs) db.creditNotes,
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
                        if (customerId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.customerId,
                            referencedTable: $$SalesTableReferences._customerIdTable(db),
                            referencedColumn: $$SalesTableReferences._customerIdTable(db).id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (saleLinesRefs)
                        await $_getPrefetchedDataByColumns<SaleRow, $SalesTable, SaleLineRow, $SaleLinesTable>(
                          currentTable: table,
                          referencedTable: $$SalesTableReferences._saleLinesRefsTable(db),
                          managerFromTypedResult: (p0) => $$SalesTableReferences(db, table, p0).saleLinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'sale_id',
                          typedResults: items,
                        ),
                      if (paymentsRefs)
                        await $_getPrefetchedDataByColumns<SaleRow, $SalesTable, PaymentRow, $PaymentsTable>(
                          currentTable: table,
                          referencedTable: $$SalesTableReferences._paymentsRefsTable(db),
                          managerFromTypedResult: (p0) => $$SalesTableReferences(db, table, p0).paymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'sale_id',
                          typedResults: items,
                        ),
                      if (creditNotesRefs)
                        await $_getPrefetchedDataByColumns<SaleRow, $SalesTable, CreditNoteRow, $CreditNotesTable>(
                          currentTable: table,
                          referencedTable: $$SalesTableReferences._creditNotesRefsTable(db),
                          managerFromTypedResult: (p0) => $$SalesTableReferences(db, table, p0).creditNotesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'sale_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SalesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SalesTable,
      SaleRow,
      $$SalesTableFilterComposer,
      $$SalesTableOrderingComposer,
      $$SalesTableAnnotationComposer,
      $$SalesTableCreateCompanionBuilder,
      $$SalesTableUpdateCompanionBuilder,
      (SaleRow, $$SalesTableReferences),
      SaleRow,
      PrefetchHooks Function({bool customerId, bool saleLinesRefs, bool paymentsRefs, bool creditNotesRefs})
    >;
typedef $$SaleLinesTableCreateCompanionBuilder = SaleLinesCompanion Function({
  Value<int> id,
  required int saleId,
  required int itemId,
  required Rational qty,
  required String unit,
  required Rational price,
  required bool priceIncludesTax,
  Value<Rational> discount,
  required Rational gstRate,
  Value<String> hsn,
  required Rational taxable,
  required Rational cgst,
  required Rational sgst,
  required Rational igst,
  required Rational stockQty,
  required Rational cost,
});
typedef $$SaleLinesTableUpdateCompanionBuilder = SaleLinesCompanion Function({
  Value<int> id,
  Value<int> saleId,
  Value<int> itemId,
  Value<Rational> qty,
  Value<String> unit,
  Value<Rational> price,
  Value<bool> priceIncludesTax,
  Value<Rational> discount,
  Value<Rational> gstRate,
  Value<String> hsn,
  Value<Rational> taxable,
  Value<Rational> cgst,
  Value<Rational> sgst,
  Value<Rational> igst,
  Value<Rational> stockQty,
  Value<Rational> cost,
});

final class $$SaleLinesTableReferences extends BaseReferences<_$AppDatabase, $SaleLinesTable, SaleLineRow> {
  $$SaleLinesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SalesTable _saleIdTable(_$AppDatabase db) => db.sales.createAlias('sale_lines__sale_id__sales__id');

  $$SalesTableProcessedTableManager get saleId {
    final $_column = $_itemColumn<int>('sale_id')!;

    final manager = $$SalesTableTableManager($_db, $_db.sales).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_saleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $ItemsTable _itemIdTable(_$AppDatabase db) => db.items.createAlias('sale_lines__item_id__items__id');

  $$ItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<int>('item_id')!;

    final manager = $$ItemsTableTableManager($_db, $_db.items).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$CreditNoteLinesTable, List<CreditNoteLineRow>> _creditNoteLinesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.creditNoteLines, aliasName: 'sale_lines__id__credit_note_lines__sale_line_id');

  $$CreditNoteLinesTableProcessedTableManager get creditNoteLinesRefs {
    final manager = $$CreditNoteLinesTableTableManager(
      $_db,
      $_db.creditNoteLines,
    ).filter((f) => f.saleLineId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_creditNoteLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$SaleLinesTableFilterComposer extends Composer<_$AppDatabase, $SaleLinesTable> {
  $$SaleLinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get unit => $composableBuilder(column: $table.unit, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get price =>
      $composableBuilder(column: $table.price, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get priceIncludesTax =>
      $composableBuilder(column: $table.priceIncludesTax, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get discount =>
      $composableBuilder(column: $table.discount, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get gstRate =>
      $composableBuilder(column: $table.gstRate, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get hsn => $composableBuilder(column: $table.hsn, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get cost =>
      $composableBuilder(column: $table.cost, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$SalesTableFilterComposer get saleId {
    final $$SalesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.sales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SalesTableFilterComposer(
            $db: $db,
            $table: $db.sales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableFilterComposer get itemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> creditNoteLinesRefs(Expression<bool> Function($$CreditNoteLinesTableFilterComposer f) f) {
    final $$CreditNoteLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.creditNoteLines,
      getReferencedColumn: (t) => t.saleLineId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNoteLinesTableFilterComposer(
            $db: $db,
            $table: $db.creditNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SaleLinesTableOrderingComposer extends Composer<_$AppDatabase, $SaleLinesTable> {
  $$SaleLinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get price =>
      $composableBuilder(column: $table.price, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get priceIncludesTax =>
      $composableBuilder(column: $table.priceIncludesTax, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get discount =>
      $composableBuilder(column: $table.discount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gstRate =>
      $composableBuilder(column: $table.gstRate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get hsn =>
      $composableBuilder(column: $table.hsn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cost =>
      $composableBuilder(column: $table.cost, builder: (column) => ColumnOrderings(column));

  $$SalesTableOrderingComposer get saleId {
    final $$SalesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.sales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SalesTableOrderingComposer(
            $db: $db,
            $table: $db.sales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableOrderingComposer get itemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SaleLinesTableAnnotationComposer extends Composer<_$AppDatabase, $SaleLinesTable> {
  $$SaleLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  GeneratedColumn<String> get unit => $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  GeneratedColumn<bool> get priceIncludesTax =>
      $composableBuilder(column: $table.priceIncludesTax, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get discount =>
      $composableBuilder(column: $table.discount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get gstRate =>
      $composableBuilder(column: $table.gstRate, builder: (column) => column);

  GeneratedColumn<String> get hsn => $composableBuilder(column: $table.hsn, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get cost =>
      $composableBuilder(column: $table.cost, builder: (column) => column);

  $$SalesTableAnnotationComposer get saleId {
    final $$SalesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.sales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SalesTableAnnotationComposer(
            $db: $db,
            $table: $db.sales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableAnnotationComposer get itemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> creditNoteLinesRefs<T extends Object>(
    Expression<T> Function($$CreditNoteLinesTableAnnotationComposer a) f,
  ) {
    final $$CreditNoteLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.creditNoteLines,
      getReferencedColumn: (t) => t.saleLineId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNoteLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.creditNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SaleLinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SaleLinesTable,
          SaleLineRow,
          $$SaleLinesTableFilterComposer,
          $$SaleLinesTableOrderingComposer,
          $$SaleLinesTableAnnotationComposer,
          $$SaleLinesTableCreateCompanionBuilder,
          $$SaleLinesTableUpdateCompanionBuilder,
          (SaleLineRow, $$SaleLinesTableReferences),
          SaleLineRow,
          PrefetchHooks Function({bool saleId, bool itemId, bool creditNoteLinesRefs})
        > {
  $$SaleLinesTableTableManager(_$AppDatabase db, $SaleLinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SaleLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SaleLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SaleLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> saleId = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<Rational> qty = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<Rational> price = const Value.absent(),
                Value<bool> priceIncludesTax = const Value.absent(),
                Value<Rational> discount = const Value.absent(),
                Value<Rational> gstRate = const Value.absent(),
                Value<String> hsn = const Value.absent(),
                Value<Rational> taxable = const Value.absent(),
                Value<Rational> cgst = const Value.absent(),
                Value<Rational> sgst = const Value.absent(),
                Value<Rational> igst = const Value.absent(),
                Value<Rational> stockQty = const Value.absent(),
                Value<Rational> cost = const Value.absent(),
              }) => SaleLinesCompanion(
                id: id,
                saleId: saleId,
                itemId: itemId,
                qty: qty,
                unit: unit,
                price: price,
                priceIncludesTax: priceIncludesTax,
                discount: discount,
                gstRate: gstRate,
                hsn: hsn,
                taxable: taxable,
                cgst: cgst,
                sgst: sgst,
                igst: igst,
                stockQty: stockQty,
                cost: cost,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int saleId,
                required int itemId,
                required Rational qty,
                required String unit,
                required Rational price,
                required bool priceIncludesTax,
                Value<Rational> discount = const Value.absent(),
                required Rational gstRate,
                Value<String> hsn = const Value.absent(),
                required Rational taxable,
                required Rational cgst,
                required Rational sgst,
                required Rational igst,
                required Rational stockQty,
                required Rational cost,
              }) => SaleLinesCompanion.insert(
                id: id,
                saleId: saleId,
                itemId: itemId,
                qty: qty,
                unit: unit,
                price: price,
                priceIncludesTax: priceIncludesTax,
                discount: discount,
                gstRate: gstRate,
                hsn: hsn,
                taxable: taxable,
                cgst: cgst,
                sgst: sgst,
                igst: igst,
                stockQty: stockQty,
                cost: cost,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$SaleLinesTable, SaleLineRow>(table), $$SaleLinesTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({saleId = false, itemId = false, creditNoteLinesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (creditNoteLinesRefs) db.creditNoteLines],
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
                    if (saleId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.saleId,
                        referencedTable: $$SaleLinesTableReferences._saleIdTable(db),
                        referencedColumn: $$SaleLinesTableReferences._saleIdTable(db).id,
                      ) as T;
                    }
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $$SaleLinesTableReferences._itemIdTable(db),
                        referencedColumn: $$SaleLinesTableReferences._itemIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (creditNoteLinesRefs)
                    await $_getPrefetchedDataByColumns<
                      SaleLineRow,
                      $SaleLinesTable,
                      CreditNoteLineRow,
                      $CreditNoteLinesTable
                    >(
                      currentTable: table,
                      referencedTable: $$SaleLinesTableReferences._creditNoteLinesRefsTable(db),
                      managerFromTypedResult: (p0) => $$SaleLinesTableReferences(db, table, p0).creditNoteLinesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'sale_line_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SaleLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SaleLinesTable,
      SaleLineRow,
      $$SaleLinesTableFilterComposer,
      $$SaleLinesTableOrderingComposer,
      $$SaleLinesTableAnnotationComposer,
      $$SaleLinesTableCreateCompanionBuilder,
      $$SaleLinesTableUpdateCompanionBuilder,
      (SaleLineRow, $$SaleLinesTableReferences),
      SaleLineRow,
      PrefetchHooks Function({bool saleId, bool itemId, bool creditNoteLinesRefs})
    >;
typedef $$PaymentsTableCreateCompanionBuilder = PaymentsCompanion Function({
  Value<int> id,
  required DateTime date,
  Value<int?> customerId,
  Value<int?> saleId,
  required Rational amount,
  required PayMode mode,
  Value<String> note,
  Value<bool> cancelled,
});
typedef $$PaymentsTableUpdateCompanionBuilder = PaymentsCompanion Function({
  Value<int> id,
  Value<DateTime> date,
  Value<int?> customerId,
  Value<int?> saleId,
  Value<Rational> amount,
  Value<PayMode> mode,
  Value<String> note,
  Value<bool> cancelled,
});

final class $$PaymentsTableReferences extends BaseReferences<_$AppDatabase, $PaymentsTable, PaymentRow> {
  $$PaymentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CustomersTable _customerIdTable(_$AppDatabase db) =>
      db.customers.createAlias('payments__customer_id__customers__id');

  $$CustomersTableProcessedTableManager? get customerId {
    final $_column = $_itemColumn<int>('customer_id');
    if ($_column == null) return null;
    final manager = $$CustomersTableTableManager($_db, $_db.customers).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_customerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $SalesTable _saleIdTable(_$AppDatabase db) => db.sales.createAlias('payments__sale_id__sales__id');

  $$SalesTableProcessedTableManager? get saleId {
    final $_column = $_itemColumn<int>('sale_id');
    if ($_column == null) return null;
    final manager = $$SalesTableTableManager($_db, $_db.sales).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_saleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PaymentsTableFilterComposer extends Composer<_$AppDatabase, $PaymentsTable> {
  $$PaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<PayMode, PayMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get cancelled =>
      $composableBuilder(column: $table.cancelled, builder: (column) => ColumnFilters(column));

  $$CustomersTableFilterComposer get customerId {
    final $$CustomersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CustomersTableFilterComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SalesTableFilterComposer get saleId {
    final $$SalesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.sales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SalesTableFilterComposer(
            $db: $db,
            $table: $db.sales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaymentsTableOrderingComposer extends Composer<_$AppDatabase, $PaymentsTable> {
  $$PaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get cancelled =>
      $composableBuilder(column: $table.cancelled, builder: (column) => ColumnOrderings(column));

  $$CustomersTableOrderingComposer get customerId {
    final $$CustomersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CustomersTableOrderingComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SalesTableOrderingComposer get saleId {
    final $$SalesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.sales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SalesTableOrderingComposer(
            $db: $db,
            $table: $db.sales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaymentsTableAnnotationComposer extends Composer<_$AppDatabase, $PaymentsTable> {
  $$PaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get date => $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PayMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get cancelled => $composableBuilder(column: $table.cancelled, builder: (column) => column);

  $$CustomersTableAnnotationComposer get customerId {
    final $$CustomersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CustomersTableAnnotationComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SalesTableAnnotationComposer get saleId {
    final $$SalesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.sales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SalesTableAnnotationComposer(
            $db: $db,
            $table: $db.sales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PaymentsTable,
          PaymentRow,
          $$PaymentsTableFilterComposer,
          $$PaymentsTableOrderingComposer,
          $$PaymentsTableAnnotationComposer,
          $$PaymentsTableCreateCompanionBuilder,
          $$PaymentsTableUpdateCompanionBuilder,
          (PaymentRow, $$PaymentsTableReferences),
          PaymentRow,
          PrefetchHooks Function({bool customerId, bool saleId})
        > {
  $$PaymentsTableTableManager(_$AppDatabase db, $PaymentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<int?> customerId = const Value.absent(),
                Value<int?> saleId = const Value.absent(),
                Value<Rational> amount = const Value.absent(),
                Value<PayMode> mode = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<bool> cancelled = const Value.absent(),
              }) => PaymentsCompanion(
                id: id,
                date: date,
                customerId: customerId,
                saleId: saleId,
                amount: amount,
                mode: mode,
                note: note,
                cancelled: cancelled,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime date,
                Value<int?> customerId = const Value.absent(),
                Value<int?> saleId = const Value.absent(),
                required Rational amount,
                required PayMode mode,
                Value<String> note = const Value.absent(),
                Value<bool> cancelled = const Value.absent(),
              }) => PaymentsCompanion.insert(
                id: id,
                date: date,
                customerId: customerId,
                saleId: saleId,
                amount: amount,
                mode: mode,
                note: note,
                cancelled: cancelled,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$PaymentsTable, PaymentRow>(table), $$PaymentsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({customerId = false, saleId = false}) {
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
                    if (customerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.customerId,
                        referencedTable: $$PaymentsTableReferences._customerIdTable(db),
                        referencedColumn: $$PaymentsTableReferences._customerIdTable(db).id,
                      ) as T;
                    }
                    if (saleId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.saleId,
                        referencedTable: $$PaymentsTableReferences._saleIdTable(db),
                        referencedColumn: $$PaymentsTableReferences._saleIdTable(db).id,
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

typedef $$PaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PaymentsTable,
      PaymentRow,
      $$PaymentsTableFilterComposer,
      $$PaymentsTableOrderingComposer,
      $$PaymentsTableAnnotationComposer,
      $$PaymentsTableCreateCompanionBuilder,
      $$PaymentsTableUpdateCompanionBuilder,
      (PaymentRow, $$PaymentsTableReferences),
      PaymentRow,
      PrefetchHooks Function({bool customerId, bool saleId})
    >;
typedef $$ExpensesTableCreateCompanionBuilder = ExpensesCompanion Function({
  Value<int> id,
  required DateTime date,
  required ExpenseKind kind,
  required String category,
  required Rational amount,
  required PayMode mode,
  Value<String> note,
  Value<bool> removed,
});
typedef $$ExpensesTableUpdateCompanionBuilder = ExpensesCompanion Function({
  Value<int> id,
  Value<DateTime> date,
  Value<ExpenseKind> kind,
  Value<String> category,
  Value<Rational> amount,
  Value<PayMode> mode,
  Value<String> note,
  Value<bool> removed,
});

class $$ExpensesTableFilterComposer extends Composer<_$AppDatabase, $ExpensesTable> {
  $$ExpensesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<ExpenseKind, ExpenseKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<PayMode, PayMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get removed =>
      $composableBuilder(column: $table.removed, builder: (column) => ColumnFilters(column));
}

class $$ExpensesTableOrderingComposer extends Composer<_$AppDatabase, $ExpensesTable> {
  $$ExpensesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get removed =>
      $composableBuilder(column: $table.removed, builder: (column) => ColumnOrderings(column));
}

class $$ExpensesTableAnnotationComposer extends Composer<_$AppDatabase, $ExpensesTable> {
  $$ExpensesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get date => $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ExpenseKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get category => $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PayMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get removed => $composableBuilder(column: $table.removed, builder: (column) => column);
}

class $$ExpensesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExpensesTable,
          ExpenseRow,
          $$ExpensesTableFilterComposer,
          $$ExpensesTableOrderingComposer,
          $$ExpensesTableAnnotationComposer,
          $$ExpensesTableCreateCompanionBuilder,
          $$ExpensesTableUpdateCompanionBuilder,
          (ExpenseRow, BaseReferences<_$AppDatabase, $ExpensesTable, ExpenseRow>),
          ExpenseRow,
          PrefetchHooks Function()
        > {
  $$ExpensesTableTableManager(_$AppDatabase db, $ExpensesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ExpensesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ExpensesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ExpensesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<ExpenseKind> kind = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<Rational> amount = const Value.absent(),
                Value<PayMode> mode = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<bool> removed = const Value.absent(),
              }) => ExpensesCompanion(
                id: id,
                date: date,
                kind: kind,
                category: category,
                amount: amount,
                mode: mode,
                note: note,
                removed: removed,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime date,
                required ExpenseKind kind,
                required String category,
                required Rational amount,
                required PayMode mode,
                Value<String> note = const Value.absent(),
                Value<bool> removed = const Value.absent(),
              }) => ExpensesCompanion.insert(
                id: id,
                date: date,
                kind: kind,
                category: category,
                amount: amount,
                mode: mode,
                note: note,
                removed: removed,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExpensesTable, ExpenseRow>(table),
                  BaseReferences<_$AppDatabase, $ExpensesTable, ExpenseRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ExpensesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExpensesTable,
      ExpenseRow,
      $$ExpensesTableFilterComposer,
      $$ExpensesTableOrderingComposer,
      $$ExpensesTableAnnotationComposer,
      $$ExpensesTableCreateCompanionBuilder,
      $$ExpensesTableUpdateCompanionBuilder,
      (ExpenseRow, BaseReferences<_$AppDatabase, $ExpensesTable, ExpenseRow>),
      ExpenseRow,
      PrefetchHooks Function()
    >;
typedef $$SalesChannelsTableCreateCompanionBuilder = SalesChannelsCompanion Function({
  Value<int> id,
  required String name,
  Value<Rational> commissionPct,
  Value<Rational> feePerBill,
  Value<bool> pricesIncludeTax,
  Value<int> sortOrder,
  Value<bool> active,
});
typedef $$SalesChannelsTableUpdateCompanionBuilder = SalesChannelsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<Rational> commissionPct,
  Value<Rational> feePerBill,
  Value<bool> pricesIncludeTax,
  Value<int> sortOrder,
  Value<bool> active,
});

class $$SalesChannelsTableFilterComposer extends Composer<_$AppDatabase, $SalesChannelsTable> {
  $$SalesChannelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get commissionPct =>
      $composableBuilder(column: $table.commissionPct, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get feePerBill =>
      $composableBuilder(column: $table.feePerBill, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get pricesIncludeTax =>
      $composableBuilder(column: $table.pricesIncludeTax, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));
}

class $$SalesChannelsTableOrderingComposer extends Composer<_$AppDatabase, $SalesChannelsTable> {
  $$SalesChannelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get commissionPct =>
      $composableBuilder(column: $table.commissionPct, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get feePerBill =>
      $composableBuilder(column: $table.feePerBill, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get pricesIncludeTax =>
      $composableBuilder(column: $table.pricesIncludeTax, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));
}

class $$SalesChannelsTableAnnotationComposer extends Composer<_$AppDatabase, $SalesChannelsTable> {
  $$SalesChannelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get commissionPct =>
      $composableBuilder(column: $table.commissionPct, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get feePerBill =>
      $composableBuilder(column: $table.feePerBill, builder: (column) => column);

  GeneratedColumn<bool> get pricesIncludeTax =>
      $composableBuilder(column: $table.pricesIncludeTax, builder: (column) => column);

  GeneratedColumn<int> get sortOrder => $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get active => $composableBuilder(column: $table.active, builder: (column) => column);
}

class $$SalesChannelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SalesChannelsTable,
          ChannelRow,
          $$SalesChannelsTableFilterComposer,
          $$SalesChannelsTableOrderingComposer,
          $$SalesChannelsTableAnnotationComposer,
          $$SalesChannelsTableCreateCompanionBuilder,
          $$SalesChannelsTableUpdateCompanionBuilder,
          (ChannelRow, BaseReferences<_$AppDatabase, $SalesChannelsTable, ChannelRow>),
          ChannelRow,
          PrefetchHooks Function()
        > {
  $$SalesChannelsTableTableManager(_$AppDatabase db, $SalesChannelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SalesChannelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SalesChannelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SalesChannelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<Rational> commissionPct = const Value.absent(),
                Value<Rational> feePerBill = const Value.absent(),
                Value<bool> pricesIncludeTax = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> active = const Value.absent(),
              }) => SalesChannelsCompanion(
                id: id,
                name: name,
                commissionPct: commissionPct,
                feePerBill: feePerBill,
                pricesIncludeTax: pricesIncludeTax,
                sortOrder: sortOrder,
                active: active,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<Rational> commissionPct = const Value.absent(),
                Value<Rational> feePerBill = const Value.absent(),
                Value<bool> pricesIncludeTax = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> active = const Value.absent(),
              }) => SalesChannelsCompanion.insert(
                id: id,
                name: name,
                commissionPct: commissionPct,
                feePerBill: feePerBill,
                pricesIncludeTax: pricesIncludeTax,
                sortOrder: sortOrder,
                active: active,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SalesChannelsTable, ChannelRow>(table),
                  BaseReferences<_$AppDatabase, $SalesChannelsTable, ChannelRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SalesChannelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SalesChannelsTable,
      ChannelRow,
      $$SalesChannelsTableFilterComposer,
      $$SalesChannelsTableOrderingComposer,
      $$SalesChannelsTableAnnotationComposer,
      $$SalesChannelsTableCreateCompanionBuilder,
      $$SalesChannelsTableUpdateCompanionBuilder,
      (ChannelRow, BaseReferences<_$AppDatabase, $SalesChannelsTable, ChannelRow>),
      ChannelRow,
      PrefetchHooks Function()
    >;
typedef $$CreditNotesTableCreateCompanionBuilder = CreditNotesCompanion Function({
  Value<int> id,
  required String noteNo,
  required DateTime date,
  required int saleId,
  Value<int?> customerId,
  required Rational taxable,
  required Rational cgst,
  required Rational sgst,
  required Rational igst,
  required Rational roundOff,
  required Rational total,
  required Rational restockedCost,
  Value<PayMode?> refundMode,
  Value<String> reason,
  Value<DateTime> createdAt,
});
typedef $$CreditNotesTableUpdateCompanionBuilder = CreditNotesCompanion Function({
  Value<int> id,
  Value<String> noteNo,
  Value<DateTime> date,
  Value<int> saleId,
  Value<int?> customerId,
  Value<Rational> taxable,
  Value<Rational> cgst,
  Value<Rational> sgst,
  Value<Rational> igst,
  Value<Rational> roundOff,
  Value<Rational> total,
  Value<Rational> restockedCost,
  Value<PayMode?> refundMode,
  Value<String> reason,
  Value<DateTime> createdAt,
});

final class $$CreditNotesTableReferences extends BaseReferences<_$AppDatabase, $CreditNotesTable, CreditNoteRow> {
  $$CreditNotesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SalesTable _saleIdTable(_$AppDatabase db) => db.sales.createAlias('credit_notes__sale_id__sales__id');

  $$SalesTableProcessedTableManager get saleId {
    final $_column = $_itemColumn<int>('sale_id')!;

    final manager = $$SalesTableTableManager($_db, $_db.sales).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_saleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CustomersTable _customerIdTable(_$AppDatabase db) =>
      db.customers.createAlias('credit_notes__customer_id__customers__id');

  $$CustomersTableProcessedTableManager? get customerId {
    final $_column = $_itemColumn<int>('customer_id');
    if ($_column == null) return null;
    final manager = $$CustomersTableTableManager($_db, $_db.customers).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_customerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$CreditNoteLinesTable, List<CreditNoteLineRow>> _creditNoteLinesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.creditNoteLines, aliasName: 'credit_notes__id__credit_note_lines__note_id');

  $$CreditNoteLinesTableProcessedTableManager get creditNoteLinesRefs {
    final manager = $$CreditNoteLinesTableTableManager(
      $_db,
      $_db.creditNoteLines,
    ).filter((f) => f.noteId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_creditNoteLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$CreditNotesTableFilterComposer extends Composer<_$AppDatabase, $CreditNotesTable> {
  $$CreditNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get noteNo =>
      $composableBuilder(column: $table.noteNo, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get roundOff =>
      $composableBuilder(column: $table.roundOff, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get restockedCost =>
      $composableBuilder(column: $table.restockedCost, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<PayMode?, PayMode, String> get refundMode =>
      $composableBuilder(column: $table.refundMode, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$SalesTableFilterComposer get saleId {
    final $$SalesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.sales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SalesTableFilterComposer(
            $db: $db,
            $table: $db.sales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CustomersTableFilterComposer get customerId {
    final $$CustomersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CustomersTableFilterComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> creditNoteLinesRefs(Expression<bool> Function($$CreditNoteLinesTableFilterComposer f) f) {
    final $$CreditNoteLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.creditNoteLines,
      getReferencedColumn: (t) => t.noteId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNoteLinesTableFilterComposer(
            $db: $db,
            $table: $db.creditNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CreditNotesTableOrderingComposer extends Composer<_$AppDatabase, $CreditNotesTable> {
  $$CreditNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get noteNo =>
      $composableBuilder(column: $table.noteNo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get roundOff =>
      $composableBuilder(column: $table.roundOff, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get restockedCost =>
      $composableBuilder(column: $table.restockedCost, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get refundMode =>
      $composableBuilder(column: $table.refundMode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$SalesTableOrderingComposer get saleId {
    final $$SalesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.sales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SalesTableOrderingComposer(
            $db: $db,
            $table: $db.sales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CustomersTableOrderingComposer get customerId {
    final $$CustomersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CustomersTableOrderingComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CreditNotesTableAnnotationComposer extends Composer<_$AppDatabase, $CreditNotesTable> {
  $$CreditNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get noteNo => $composableBuilder(column: $table.noteNo, builder: (column) => column);

  GeneratedColumn<DateTime> get date => $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get roundOff =>
      $composableBuilder(column: $table.roundOff, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get restockedCost =>
      $composableBuilder(column: $table.restockedCost, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PayMode?, String> get refundMode =>
      $composableBuilder(column: $table.refundMode, builder: (column) => column);

  GeneratedColumn<String> get reason => $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SalesTableAnnotationComposer get saleId {
    final $$SalesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.sales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SalesTableAnnotationComposer(
            $db: $db,
            $table: $db.sales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CustomersTableAnnotationComposer get customerId {
    final $$CustomersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CustomersTableAnnotationComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> creditNoteLinesRefs<T extends Object>(
    Expression<T> Function($$CreditNoteLinesTableAnnotationComposer a) f,
  ) {
    final $$CreditNoteLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.creditNoteLines,
      getReferencedColumn: (t) => t.noteId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNoteLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.creditNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CreditNotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CreditNotesTable,
          CreditNoteRow,
          $$CreditNotesTableFilterComposer,
          $$CreditNotesTableOrderingComposer,
          $$CreditNotesTableAnnotationComposer,
          $$CreditNotesTableCreateCompanionBuilder,
          $$CreditNotesTableUpdateCompanionBuilder,
          (CreditNoteRow, $$CreditNotesTableReferences),
          CreditNoteRow,
          PrefetchHooks Function({bool saleId, bool customerId, bool creditNoteLinesRefs})
        > {
  $$CreditNotesTableTableManager(_$AppDatabase db, $CreditNotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CreditNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CreditNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CreditNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> noteNo = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<int> saleId = const Value.absent(),
                Value<int?> customerId = const Value.absent(),
                Value<Rational> taxable = const Value.absent(),
                Value<Rational> cgst = const Value.absent(),
                Value<Rational> sgst = const Value.absent(),
                Value<Rational> igst = const Value.absent(),
                Value<Rational> roundOff = const Value.absent(),
                Value<Rational> total = const Value.absent(),
                Value<Rational> restockedCost = const Value.absent(),
                Value<PayMode?> refundMode = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CreditNotesCompanion(
                id: id,
                noteNo: noteNo,
                date: date,
                saleId: saleId,
                customerId: customerId,
                taxable: taxable,
                cgst: cgst,
                sgst: sgst,
                igst: igst,
                roundOff: roundOff,
                total: total,
                restockedCost: restockedCost,
                refundMode: refundMode,
                reason: reason,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String noteNo,
                required DateTime date,
                required int saleId,
                Value<int?> customerId = const Value.absent(),
                required Rational taxable,
                required Rational cgst,
                required Rational sgst,
                required Rational igst,
                required Rational roundOff,
                required Rational total,
                required Rational restockedCost,
                Value<PayMode?> refundMode = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CreditNotesCompanion.insert(
                id: id,
                noteNo: noteNo,
                date: date,
                saleId: saleId,
                customerId: customerId,
                taxable: taxable,
                cgst: cgst,
                sgst: sgst,
                igst: igst,
                roundOff: roundOff,
                total: total,
                restockedCost: restockedCost,
                refundMode: refundMode,
                reason: reason,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable<$CreditNotesTable, CreditNoteRow>(table), $$CreditNotesTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({saleId = false, customerId = false, creditNoteLinesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (creditNoteLinesRefs) db.creditNoteLines],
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
                    if (saleId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.saleId,
                        referencedTable: $$CreditNotesTableReferences._saleIdTable(db),
                        referencedColumn: $$CreditNotesTableReferences._saleIdTable(db).id,
                      ) as T;
                    }
                    if (customerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.customerId,
                        referencedTable: $$CreditNotesTableReferences._customerIdTable(db),
                        referencedColumn: $$CreditNotesTableReferences._customerIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (creditNoteLinesRefs)
                    await $_getPrefetchedDataByColumns<
                      CreditNoteRow,
                      $CreditNotesTable,
                      CreditNoteLineRow,
                      $CreditNoteLinesTable
                    >(
                      currentTable: table,
                      referencedTable: $$CreditNotesTableReferences._creditNoteLinesRefsTable(db),
                      managerFromTypedResult: (p0) => $$CreditNotesTableReferences(db, table, p0).creditNoteLinesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'note_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CreditNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CreditNotesTable,
      CreditNoteRow,
      $$CreditNotesTableFilterComposer,
      $$CreditNotesTableOrderingComposer,
      $$CreditNotesTableAnnotationComposer,
      $$CreditNotesTableCreateCompanionBuilder,
      $$CreditNotesTableUpdateCompanionBuilder,
      (CreditNoteRow, $$CreditNotesTableReferences),
      CreditNoteRow,
      PrefetchHooks Function({bool saleId, bool customerId, bool creditNoteLinesRefs})
    >;
typedef $$CreditNoteLinesTableCreateCompanionBuilder = CreditNoteLinesCompanion Function({
  Value<int> id,
  required int noteId,
  required int saleLineId,
  required int itemId,
  required Rational qty,
  required Rational stockQty,
  required Rational taxable,
  required Rational cgst,
  required Rational sgst,
  required Rational igst,
  required Rational cost,
  required bool restocked,
});
typedef $$CreditNoteLinesTableUpdateCompanionBuilder = CreditNoteLinesCompanion Function({
  Value<int> id,
  Value<int> noteId,
  Value<int> saleLineId,
  Value<int> itemId,
  Value<Rational> qty,
  Value<Rational> stockQty,
  Value<Rational> taxable,
  Value<Rational> cgst,
  Value<Rational> sgst,
  Value<Rational> igst,
  Value<Rational> cost,
  Value<bool> restocked,
});

final class $$CreditNoteLinesTableReferences
    extends BaseReferences<_$AppDatabase, $CreditNoteLinesTable, CreditNoteLineRow> {
  $$CreditNoteLinesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CreditNotesTable _noteIdTable(_$AppDatabase db) =>
      db.creditNotes.createAlias('credit_note_lines__note_id__credit_notes__id');

  $$CreditNotesTableProcessedTableManager get noteId {
    final $_column = $_itemColumn<int>('note_id')!;

    final manager = $$CreditNotesTableTableManager($_db, $_db.creditNotes).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_noteIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $SaleLinesTable _saleLineIdTable(_$AppDatabase db) =>
      db.saleLines.createAlias('credit_note_lines__sale_line_id__sale_lines__id');

  $$SaleLinesTableProcessedTableManager get saleLineId {
    final $_column = $_itemColumn<int>('sale_line_id')!;

    final manager = $$SaleLinesTableTableManager($_db, $_db.saleLines).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_saleLineIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $ItemsTable _itemIdTable(_$AppDatabase db) => db.items.createAlias('credit_note_lines__item_id__items__id');

  $$ItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<int>('item_id')!;

    final manager = $$ItemsTableTableManager($_db, $_db.items).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$CreditNoteLinesTableFilterComposer extends Composer<_$AppDatabase, $CreditNoteLinesTable> {
  $$CreditNoteLinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get cost =>
      $composableBuilder(column: $table.cost, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get restocked =>
      $composableBuilder(column: $table.restocked, builder: (column) => ColumnFilters(column));

  $$CreditNotesTableFilterComposer get noteId {
    final $$CreditNotesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.noteId,
      referencedTable: $db.creditNotes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNotesTableFilterComposer(
            $db: $db,
            $table: $db.creditNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SaleLinesTableFilterComposer get saleLineId {
    final $$SaleLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleLineId,
      referencedTable: $db.saleLines,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SaleLinesTableFilterComposer(
            $db: $db,
            $table: $db.saleLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableFilterComposer get itemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CreditNoteLinesTableOrderingComposer extends Composer<_$AppDatabase, $CreditNoteLinesTable> {
  $$CreditNoteLinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cost =>
      $composableBuilder(column: $table.cost, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get restocked =>
      $composableBuilder(column: $table.restocked, builder: (column) => ColumnOrderings(column));

  $$CreditNotesTableOrderingComposer get noteId {
    final $$CreditNotesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.noteId,
      referencedTable: $db.creditNotes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNotesTableOrderingComposer(
            $db: $db,
            $table: $db.creditNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SaleLinesTableOrderingComposer get saleLineId {
    final $$SaleLinesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleLineId,
      referencedTable: $db.saleLines,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SaleLinesTableOrderingComposer(
            $db: $db,
            $table: $db.saleLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableOrderingComposer get itemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CreditNoteLinesTableAnnotationComposer extends Composer<_$AppDatabase, $CreditNoteLinesTable> {
  $$CreditNoteLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get cgst =>
      $composableBuilder(column: $table.cgst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get sgst =>
      $composableBuilder(column: $table.sgst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get igst =>
      $composableBuilder(column: $table.igst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get cost =>
      $composableBuilder(column: $table.cost, builder: (column) => column);

  GeneratedColumn<bool> get restocked => $composableBuilder(column: $table.restocked, builder: (column) => column);

  $$CreditNotesTableAnnotationComposer get noteId {
    final $$CreditNotesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.noteId,
      referencedTable: $db.creditNotes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CreditNotesTableAnnotationComposer(
            $db: $db,
            $table: $db.creditNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SaleLinesTableAnnotationComposer get saleLineId {
    final $$SaleLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleLineId,
      referencedTable: $db.saleLines,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SaleLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.saleLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableAnnotationComposer get itemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CreditNoteLinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CreditNoteLinesTable,
          CreditNoteLineRow,
          $$CreditNoteLinesTableFilterComposer,
          $$CreditNoteLinesTableOrderingComposer,
          $$CreditNoteLinesTableAnnotationComposer,
          $$CreditNoteLinesTableCreateCompanionBuilder,
          $$CreditNoteLinesTableUpdateCompanionBuilder,
          (CreditNoteLineRow, $$CreditNoteLinesTableReferences),
          CreditNoteLineRow,
          PrefetchHooks Function({bool noteId, bool saleLineId, bool itemId})
        > {
  $$CreditNoteLinesTableTableManager(_$AppDatabase db, $CreditNoteLinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CreditNoteLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CreditNoteLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CreditNoteLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> noteId = const Value.absent(),
                Value<int> saleLineId = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<Rational> qty = const Value.absent(),
                Value<Rational> stockQty = const Value.absent(),
                Value<Rational> taxable = const Value.absent(),
                Value<Rational> cgst = const Value.absent(),
                Value<Rational> sgst = const Value.absent(),
                Value<Rational> igst = const Value.absent(),
                Value<Rational> cost = const Value.absent(),
                Value<bool> restocked = const Value.absent(),
              }) => CreditNoteLinesCompanion(
                id: id,
                noteId: noteId,
                saleLineId: saleLineId,
                itemId: itemId,
                qty: qty,
                stockQty: stockQty,
                taxable: taxable,
                cgst: cgst,
                sgst: sgst,
                igst: igst,
                cost: cost,
                restocked: restocked,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int noteId,
                required int saleLineId,
                required int itemId,
                required Rational qty,
                required Rational stockQty,
                required Rational taxable,
                required Rational cgst,
                required Rational sgst,
                required Rational igst,
                required Rational cost,
                required bool restocked,
              }) => CreditNoteLinesCompanion.insert(
                id: id,
                noteId: noteId,
                saleLineId: saleLineId,
                itemId: itemId,
                qty: qty,
                stockQty: stockQty,
                taxable: taxable,
                cgst: cgst,
                sgst: sgst,
                igst: igst,
                cost: cost,
                restocked: restocked,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CreditNoteLinesTable, CreditNoteLineRow>(table),
                  $$CreditNoteLinesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({noteId = false, saleLineId = false, itemId = false}) {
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
                    if (noteId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.noteId,
                        referencedTable: $$CreditNoteLinesTableReferences._noteIdTable(db),
                        referencedColumn: $$CreditNoteLinesTableReferences._noteIdTable(db).id,
                      ) as T;
                    }
                    if (saleLineId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.saleLineId,
                        referencedTable: $$CreditNoteLinesTableReferences._saleLineIdTable(db),
                        referencedColumn: $$CreditNoteLinesTableReferences._saleLineIdTable(db).id,
                      ) as T;
                    }
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $$CreditNoteLinesTableReferences._itemIdTable(db),
                        referencedColumn: $$CreditNoteLinesTableReferences._itemIdTable(db).id,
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

typedef $$CreditNoteLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CreditNoteLinesTable,
      CreditNoteLineRow,
      $$CreditNoteLinesTableFilterComposer,
      $$CreditNoteLinesTableOrderingComposer,
      $$CreditNoteLinesTableAnnotationComposer,
      $$CreditNoteLinesTableCreateCompanionBuilder,
      $$CreditNoteLinesTableUpdateCompanionBuilder,
      (CreditNoteLineRow, $$CreditNoteLinesTableReferences),
      CreditNoteLineRow,
      PrefetchHooks Function({bool noteId, bool saleLineId, bool itemId})
    >;
typedef $$DebitNotesTableCreateCompanionBuilder = DebitNotesCompanion Function({
  Value<int> id,
  required String noteNo,
  required DateTime date,
  required int billId,
  Value<int?> supplierId,
  required Rational taxable,
  required Rational gst,
  required Rational total,
  required Rational stockValue,
  required Rational loss,
  Value<String> settlement,
  Value<String> reason,
  Value<DateTime> createdAt,
});
typedef $$DebitNotesTableUpdateCompanionBuilder = DebitNotesCompanion Function({
  Value<int> id,
  Value<String> noteNo,
  Value<DateTime> date,
  Value<int> billId,
  Value<int?> supplierId,
  Value<Rational> taxable,
  Value<Rational> gst,
  Value<Rational> total,
  Value<Rational> stockValue,
  Value<Rational> loss,
  Value<String> settlement,
  Value<String> reason,
  Value<DateTime> createdAt,
});

final class $$DebitNotesTableReferences extends BaseReferences<_$AppDatabase, $DebitNotesTable, DebitNoteRow> {
  $$DebitNotesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PurchaseBillsTable _billIdTable(_$AppDatabase db) =>
      db.purchaseBills.createAlias('debit_notes__bill_id__purchase_bills__id');

  $$PurchaseBillsTableProcessedTableManager get billId {
    final $_column = $_itemColumn<int>('bill_id')!;

    final manager = $$PurchaseBillsTableTableManager($_db, $_db.purchaseBills).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_billIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $SuppliersTable _supplierIdTable(_$AppDatabase db) =>
      db.suppliers.createAlias('debit_notes__supplier_id__suppliers__id');

  $$SuppliersTableProcessedTableManager? get supplierId {
    final $_column = $_itemColumn<int>('supplier_id');
    if ($_column == null) return null;
    final manager = $$SuppliersTableTableManager($_db, $_db.suppliers).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_supplierIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$DebitNoteLinesTable, List<DebitNoteLineRow>> _debitNoteLinesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.debitNoteLines, aliasName: 'debit_notes__id__debit_note_lines__note_id');

  $$DebitNoteLinesTableProcessedTableManager get debitNoteLinesRefs {
    final manager = $$DebitNoteLinesTableTableManager(
      $_db,
      $_db.debitNoteLines,
    ).filter((f) => f.noteId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_debitNoteLinesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$DebitNotesTableFilterComposer extends Composer<_$AppDatabase, $DebitNotesTable> {
  $$DebitNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get noteNo =>
      $composableBuilder(column: $table.noteNo, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get stockValue =>
      $composableBuilder(column: $table.stockValue, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get loss =>
      $composableBuilder(column: $table.loss, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get settlement =>
      $composableBuilder(column: $table.settlement, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$PurchaseBillsTableFilterComposer get billId {
    final $$PurchaseBillsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableFilterComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SuppliersTableFilterComposer get supplierId {
    final $$SuppliersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplierId,
      referencedTable: $db.suppliers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SuppliersTableFilterComposer(
            $db: $db,
            $table: $db.suppliers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> debitNoteLinesRefs(Expression<bool> Function($$DebitNoteLinesTableFilterComposer f) f) {
    final $$DebitNoteLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitNoteLines,
      getReferencedColumn: (t) => t.noteId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNoteLinesTableFilterComposer(
            $db: $db,
            $table: $db.debitNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DebitNotesTableOrderingComposer extends Composer<_$AppDatabase, $DebitNotesTable> {
  $$DebitNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get noteNo =>
      $composableBuilder(column: $table.noteNo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stockValue =>
      $composableBuilder(column: $table.stockValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get loss =>
      $composableBuilder(column: $table.loss, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get settlement =>
      $composableBuilder(column: $table.settlement, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$PurchaseBillsTableOrderingComposer get billId {
    final $$PurchaseBillsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableOrderingComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SuppliersTableOrderingComposer get supplierId {
    final $$SuppliersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplierId,
      referencedTable: $db.suppliers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SuppliersTableOrderingComposer(
            $db: $db,
            $table: $db.suppliers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DebitNotesTableAnnotationComposer extends Composer<_$AppDatabase, $DebitNotesTable> {
  $$DebitNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get noteNo => $composableBuilder(column: $table.noteNo, builder: (column) => column);

  GeneratedColumn<DateTime> get date => $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get stockValue =>
      $composableBuilder(column: $table.stockValue, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get loss =>
      $composableBuilder(column: $table.loss, builder: (column) => column);

  GeneratedColumn<String> get settlement => $composableBuilder(column: $table.settlement, builder: (column) => column);

  GeneratedColumn<String> get reason => $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$PurchaseBillsTableAnnotationComposer get billId {
    final $$PurchaseBillsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableAnnotationComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SuppliersTableAnnotationComposer get supplierId {
    final $$SuppliersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplierId,
      referencedTable: $db.suppliers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SuppliersTableAnnotationComposer(
            $db: $db,
            $table: $db.suppliers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> debitNoteLinesRefs<T extends Object>(
    Expression<T> Function($$DebitNoteLinesTableAnnotationComposer a) f,
  ) {
    final $$DebitNoteLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitNoteLines,
      getReferencedColumn: (t) => t.noteId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNoteLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.debitNoteLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DebitNotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DebitNotesTable,
          DebitNoteRow,
          $$DebitNotesTableFilterComposer,
          $$DebitNotesTableOrderingComposer,
          $$DebitNotesTableAnnotationComposer,
          $$DebitNotesTableCreateCompanionBuilder,
          $$DebitNotesTableUpdateCompanionBuilder,
          (DebitNoteRow, $$DebitNotesTableReferences),
          DebitNoteRow,
          PrefetchHooks Function({bool billId, bool supplierId, bool debitNoteLinesRefs})
        > {
  $$DebitNotesTableTableManager(_$AppDatabase db, $DebitNotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DebitNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$DebitNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$DebitNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> noteNo = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<int> billId = const Value.absent(),
                Value<int?> supplierId = const Value.absent(),
                Value<Rational> taxable = const Value.absent(),
                Value<Rational> gst = const Value.absent(),
                Value<Rational> total = const Value.absent(),
                Value<Rational> stockValue = const Value.absent(),
                Value<Rational> loss = const Value.absent(),
                Value<String> settlement = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DebitNotesCompanion(
                id: id,
                noteNo: noteNo,
                date: date,
                billId: billId,
                supplierId: supplierId,
                taxable: taxable,
                gst: gst,
                total: total,
                stockValue: stockValue,
                loss: loss,
                settlement: settlement,
                reason: reason,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String noteNo,
                required DateTime date,
                required int billId,
                Value<int?> supplierId = const Value.absent(),
                required Rational taxable,
                required Rational gst,
                required Rational total,
                required Rational stockValue,
                required Rational loss,
                Value<String> settlement = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DebitNotesCompanion.insert(
                id: id,
                noteNo: noteNo,
                date: date,
                billId: billId,
                supplierId: supplierId,
                taxable: taxable,
                gst: gst,
                total: total,
                stockValue: stockValue,
                loss: loss,
                settlement: settlement,
                reason: reason,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (e.readTable<$DebitNotesTable, DebitNoteRow>(table), $$DebitNotesTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({billId = false, supplierId = false, debitNoteLinesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (debitNoteLinesRefs) db.debitNoteLines],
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
                    if (billId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.billId,
                        referencedTable: $$DebitNotesTableReferences._billIdTable(db),
                        referencedColumn: $$DebitNotesTableReferences._billIdTable(db).id,
                      ) as T;
                    }
                    if (supplierId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.supplierId,
                        referencedTable: $$DebitNotesTableReferences._supplierIdTable(db),
                        referencedColumn: $$DebitNotesTableReferences._supplierIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (debitNoteLinesRefs)
                    await $_getPrefetchedDataByColumns<
                      DebitNoteRow,
                      $DebitNotesTable,
                      DebitNoteLineRow,
                      $DebitNoteLinesTable
                    >(
                      currentTable: table,
                      referencedTable: $$DebitNotesTableReferences._debitNoteLinesRefsTable(db),
                      managerFromTypedResult: (p0) => $$DebitNotesTableReferences(db, table, p0).debitNoteLinesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'note_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DebitNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DebitNotesTable,
      DebitNoteRow,
      $$DebitNotesTableFilterComposer,
      $$DebitNotesTableOrderingComposer,
      $$DebitNotesTableAnnotationComposer,
      $$DebitNotesTableCreateCompanionBuilder,
      $$DebitNotesTableUpdateCompanionBuilder,
      (DebitNoteRow, $$DebitNotesTableReferences),
      DebitNoteRow,
      PrefetchHooks Function({bool billId, bool supplierId, bool debitNoteLinesRefs})
    >;
typedef $$DebitNoteLinesTableCreateCompanionBuilder = DebitNoteLinesCompanion Function({
  Value<int> id,
  required int noteId,
  required int billLineId,
  required int itemId,
  required Rational qty,
  required Rational stockQty,
  required Rational taxable,
  required Rational gst,
  required Rational stockValue,
});
typedef $$DebitNoteLinesTableUpdateCompanionBuilder = DebitNoteLinesCompanion Function({
  Value<int> id,
  Value<int> noteId,
  Value<int> billLineId,
  Value<int> itemId,
  Value<Rational> qty,
  Value<Rational> stockQty,
  Value<Rational> taxable,
  Value<Rational> gst,
  Value<Rational> stockValue,
});

final class $$DebitNoteLinesTableReferences
    extends BaseReferences<_$AppDatabase, $DebitNoteLinesTable, DebitNoteLineRow> {
  $$DebitNoteLinesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DebitNotesTable _noteIdTable(_$AppDatabase db) =>
      db.debitNotes.createAlias('debit_note_lines__note_id__debit_notes__id');

  $$DebitNotesTableProcessedTableManager get noteId {
    final $_column = $_itemColumn<int>('note_id')!;

    final manager = $$DebitNotesTableTableManager($_db, $_db.debitNotes).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_noteIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $PurchaseBillLinesTable _billLineIdTable(_$AppDatabase db) =>
      db.purchaseBillLines.createAlias('debit_note_lines__bill_line_id__purchase_bill_lines__id');

  $$PurchaseBillLinesTableProcessedTableManager get billLineId {
    final $_column = $_itemColumn<int>('bill_line_id')!;

    final manager = $$PurchaseBillLinesTableTableManager(
      $_db,
      $_db.purchaseBillLines,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_billLineIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $ItemsTable _itemIdTable(_$AppDatabase db) => db.items.createAlias('debit_note_lines__item_id__items__id');

  $$ItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<int>('item_id')!;

    final manager = $$ItemsTableTableManager($_db, $_db.items).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$DebitNoteLinesTableFilterComposer extends Composer<_$AppDatabase, $DebitNoteLinesTable> {
  $$DebitNoteLinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get stockValue =>
      $composableBuilder(column: $table.stockValue, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$DebitNotesTableFilterComposer get noteId {
    final $$DebitNotesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.noteId,
      referencedTable: $db.debitNotes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNotesTableFilterComposer(
            $db: $db,
            $table: $db.debitNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PurchaseBillLinesTableFilterComposer get billLineId {
    final $$PurchaseBillLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billLineId,
      referencedTable: $db.purchaseBillLines,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillLinesTableFilterComposer(
            $db: $db,
            $table: $db.purchaseBillLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableFilterComposer get itemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DebitNoteLinesTableOrderingComposer extends Composer<_$AppDatabase, $DebitNoteLinesTable> {
  $$DebitNoteLinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stockValue =>
      $composableBuilder(column: $table.stockValue, builder: (column) => ColumnOrderings(column));

  $$DebitNotesTableOrderingComposer get noteId {
    final $$DebitNotesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.noteId,
      referencedTable: $db.debitNotes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNotesTableOrderingComposer(
            $db: $db,
            $table: $db.debitNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PurchaseBillLinesTableOrderingComposer get billLineId {
    final $$PurchaseBillLinesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billLineId,
      referencedTable: $db.purchaseBillLines,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillLinesTableOrderingComposer(
            $db: $db,
            $table: $db.purchaseBillLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableOrderingComposer get itemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DebitNoteLinesTableAnnotationComposer extends Composer<_$AppDatabase, $DebitNoteLinesTable> {
  $$DebitNoteLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get taxable =>
      $composableBuilder(column: $table.taxable, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get gst =>
      $composableBuilder(column: $table.gst, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get stockValue =>
      $composableBuilder(column: $table.stockValue, builder: (column) => column);

  $$DebitNotesTableAnnotationComposer get noteId {
    final $$DebitNotesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.noteId,
      referencedTable: $db.debitNotes,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DebitNotesTableAnnotationComposer(
            $db: $db,
            $table: $db.debitNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PurchaseBillLinesTableAnnotationComposer get billLineId {
    final $$PurchaseBillLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billLineId,
      referencedTable: $db.purchaseBillLines,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.purchaseBillLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ItemsTableAnnotationComposer get itemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DebitNoteLinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DebitNoteLinesTable,
          DebitNoteLineRow,
          $$DebitNoteLinesTableFilterComposer,
          $$DebitNoteLinesTableOrderingComposer,
          $$DebitNoteLinesTableAnnotationComposer,
          $$DebitNoteLinesTableCreateCompanionBuilder,
          $$DebitNoteLinesTableUpdateCompanionBuilder,
          (DebitNoteLineRow, $$DebitNoteLinesTableReferences),
          DebitNoteLineRow,
          PrefetchHooks Function({bool noteId, bool billLineId, bool itemId})
        > {
  $$DebitNoteLinesTableTableManager(_$AppDatabase db, $DebitNoteLinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DebitNoteLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$DebitNoteLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$DebitNoteLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> noteId = const Value.absent(),
                Value<int> billLineId = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<Rational> qty = const Value.absent(),
                Value<Rational> stockQty = const Value.absent(),
                Value<Rational> taxable = const Value.absent(),
                Value<Rational> gst = const Value.absent(),
                Value<Rational> stockValue = const Value.absent(),
              }) => DebitNoteLinesCompanion(
                id: id,
                noteId: noteId,
                billLineId: billLineId,
                itemId: itemId,
                qty: qty,
                stockQty: stockQty,
                taxable: taxable,
                gst: gst,
                stockValue: stockValue,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int noteId,
                required int billLineId,
                required int itemId,
                required Rational qty,
                required Rational stockQty,
                required Rational taxable,
                required Rational gst,
                required Rational stockValue,
              }) => DebitNoteLinesCompanion.insert(
                id: id,
                noteId: noteId,
                billLineId: billLineId,
                itemId: itemId,
                qty: qty,
                stockQty: stockQty,
                taxable: taxable,
                gst: gst,
                stockValue: stockValue,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DebitNoteLinesTable, DebitNoteLineRow>(table),
                  $$DebitNoteLinesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({noteId = false, billLineId = false, itemId = false}) {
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
                    if (noteId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.noteId,
                        referencedTable: $$DebitNoteLinesTableReferences._noteIdTable(db),
                        referencedColumn: $$DebitNoteLinesTableReferences._noteIdTable(db).id,
                      ) as T;
                    }
                    if (billLineId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.billLineId,
                        referencedTable: $$DebitNoteLinesTableReferences._billLineIdTable(db),
                        referencedColumn: $$DebitNoteLinesTableReferences._billLineIdTable(db).id,
                      ) as T;
                    }
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $$DebitNoteLinesTableReferences._itemIdTable(db),
                        referencedColumn: $$DebitNoteLinesTableReferences._itemIdTable(db).id,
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

typedef $$DebitNoteLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DebitNoteLinesTable,
      DebitNoteLineRow,
      $$DebitNoteLinesTableFilterComposer,
      $$DebitNoteLinesTableOrderingComposer,
      $$DebitNoteLinesTableAnnotationComposer,
      $$DebitNoteLinesTableCreateCompanionBuilder,
      $$DebitNoteLinesTableUpdateCompanionBuilder,
      (DebitNoteLineRow, $$DebitNoteLinesTableReferences),
      DebitNoteLineRow,
      PrefetchHooks Function({bool noteId, bool billLineId, bool itemId})
    >;
typedef $$SupplierPaymentsTableCreateCompanionBuilder = SupplierPaymentsCompanion Function({
  Value<int> id,
  required DateTime date,
  Value<int?> supplierId,
  Value<int?> billId,
  required Rational amount,
  required PayMode mode,
  Value<String> note,
  Value<bool> cancelled,
});
typedef $$SupplierPaymentsTableUpdateCompanionBuilder = SupplierPaymentsCompanion Function({
  Value<int> id,
  Value<DateTime> date,
  Value<int?> supplierId,
  Value<int?> billId,
  Value<Rational> amount,
  Value<PayMode> mode,
  Value<String> note,
  Value<bool> cancelled,
});

final class $$SupplierPaymentsTableReferences
    extends BaseReferences<_$AppDatabase, $SupplierPaymentsTable, SupplierPaymentRow> {
  $$SupplierPaymentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SuppliersTable _supplierIdTable(_$AppDatabase db) =>
      db.suppliers.createAlias('supplier_payments__supplier_id__suppliers__id');

  $$SuppliersTableProcessedTableManager? get supplierId {
    final $_column = $_itemColumn<int>('supplier_id');
    if ($_column == null) return null;
    final manager = $$SuppliersTableTableManager($_db, $_db.suppliers).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_supplierIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $PurchaseBillsTable _billIdTable(_$AppDatabase db) =>
      db.purchaseBills.createAlias('supplier_payments__bill_id__purchase_bills__id');

  $$PurchaseBillsTableProcessedTableManager? get billId {
    final $_column = $_itemColumn<int>('bill_id');
    if ($_column == null) return null;
    final manager = $$PurchaseBillsTableTableManager($_db, $_db.purchaseBills).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_billIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$SupplierPaymentsTableFilterComposer extends Composer<_$AppDatabase, $SupplierPaymentsTable> {
  $$SupplierPaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<PayMode, PayMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get cancelled =>
      $composableBuilder(column: $table.cancelled, builder: (column) => ColumnFilters(column));

  $$SuppliersTableFilterComposer get supplierId {
    final $$SuppliersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplierId,
      referencedTable: $db.suppliers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SuppliersTableFilterComposer(
            $db: $db,
            $table: $db.suppliers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PurchaseBillsTableFilterComposer get billId {
    final $$PurchaseBillsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableFilterComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SupplierPaymentsTableOrderingComposer extends Composer<_$AppDatabase, $SupplierPaymentsTable> {
  $$SupplierPaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get date =>
      $composableBuilder(column: $table.date, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get cancelled =>
      $composableBuilder(column: $table.cancelled, builder: (column) => ColumnOrderings(column));

  $$SuppliersTableOrderingComposer get supplierId {
    final $$SuppliersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplierId,
      referencedTable: $db.suppliers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SuppliersTableOrderingComposer(
            $db: $db,
            $table: $db.suppliers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PurchaseBillsTableOrderingComposer get billId {
    final $$PurchaseBillsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableOrderingComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SupplierPaymentsTableAnnotationComposer extends Composer<_$AppDatabase, $SupplierPaymentsTable> {
  $$SupplierPaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get date => $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PayMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get cancelled => $composableBuilder(column: $table.cancelled, builder: (column) => column);

  $$SuppliersTableAnnotationComposer get supplierId {
    final $$SuppliersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplierId,
      referencedTable: $db.suppliers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SuppliersTableAnnotationComposer(
            $db: $db,
            $table: $db.suppliers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PurchaseBillsTableAnnotationComposer get billId {
    final $$PurchaseBillsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.billId,
      referencedTable: $db.purchaseBills,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PurchaseBillsTableAnnotationComposer(
            $db: $db,
            $table: $db.purchaseBills,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SupplierPaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SupplierPaymentsTable,
          SupplierPaymentRow,
          $$SupplierPaymentsTableFilterComposer,
          $$SupplierPaymentsTableOrderingComposer,
          $$SupplierPaymentsTableAnnotationComposer,
          $$SupplierPaymentsTableCreateCompanionBuilder,
          $$SupplierPaymentsTableUpdateCompanionBuilder,
          (SupplierPaymentRow, $$SupplierPaymentsTableReferences),
          SupplierPaymentRow,
          PrefetchHooks Function({bool supplierId, bool billId})
        > {
  $$SupplierPaymentsTableTableManager(_$AppDatabase db, $SupplierPaymentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SupplierPaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SupplierPaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SupplierPaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> date = const Value.absent(),
                Value<int?> supplierId = const Value.absent(),
                Value<int?> billId = const Value.absent(),
                Value<Rational> amount = const Value.absent(),
                Value<PayMode> mode = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<bool> cancelled = const Value.absent(),
              }) => SupplierPaymentsCompanion(
                id: id,
                date: date,
                supplierId: supplierId,
                billId: billId,
                amount: amount,
                mode: mode,
                note: note,
                cancelled: cancelled,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime date,
                Value<int?> supplierId = const Value.absent(),
                Value<int?> billId = const Value.absent(),
                required Rational amount,
                required PayMode mode,
                Value<String> note = const Value.absent(),
                Value<bool> cancelled = const Value.absent(),
              }) => SupplierPaymentsCompanion.insert(
                id: id,
                date: date,
                supplierId: supplierId,
                billId: billId,
                amount: amount,
                mode: mode,
                note: note,
                cancelled: cancelled,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SupplierPaymentsTable, SupplierPaymentRow>(table),
                  $$SupplierPaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({supplierId = false, billId = false}) {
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
                    if (supplierId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.supplierId,
                        referencedTable: $$SupplierPaymentsTableReferences._supplierIdTable(db),
                        referencedColumn: $$SupplierPaymentsTableReferences._supplierIdTable(db).id,
                      ) as T;
                    }
                    if (billId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.billId,
                        referencedTable: $$SupplierPaymentsTableReferences._billIdTable(db),
                        referencedColumn: $$SupplierPaymentsTableReferences._billIdTable(db).id,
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

typedef $$SupplierPaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SupplierPaymentsTable,
      SupplierPaymentRow,
      $$SupplierPaymentsTableFilterComposer,
      $$SupplierPaymentsTableOrderingComposer,
      $$SupplierPaymentsTableAnnotationComposer,
      $$SupplierPaymentsTableCreateCompanionBuilder,
      $$SupplierPaymentsTableUpdateCompanionBuilder,
      (SupplierPaymentRow, $$SupplierPaymentsTableReferences),
      SupplierPaymentRow,
      PrefetchHooks Function({bool supplierId, bool billId})
    >;
typedef $$RevisionsTableCreateCompanionBuilder = RevisionsCompanion Function({
  Value<int> id,
  required String kind,
  required int docId,
  required DateTime at,
  Value<String> reason,
  required Rational oldTotal,
  required Rational newTotal,
  required String snapshot,
});
typedef $$RevisionsTableUpdateCompanionBuilder = RevisionsCompanion Function({
  Value<int> id,
  Value<String> kind,
  Value<int> docId,
  Value<DateTime> at,
  Value<String> reason,
  Value<Rational> oldTotal,
  Value<Rational> newTotal,
  Value<String> snapshot,
});

class $$RevisionsTableFilterComposer extends Composer<_$AppDatabase, $RevisionsTable> {
  $$RevisionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get docId => $composableBuilder(column: $table.docId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get oldTotal =>
      $composableBuilder(column: $table.oldTotal, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Rational, Rational, String> get newTotal =>
      $composableBuilder(column: $table.newTotal, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get snapshot =>
      $composableBuilder(column: $table.snapshot, builder: (column) => ColumnFilters(column));
}

class $$RevisionsTableOrderingComposer extends Composer<_$AppDatabase, $RevisionsTable> {
  $$RevisionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get docId =>
      $composableBuilder(column: $table.docId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get oldTotal =>
      $composableBuilder(column: $table.oldTotal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get newTotal =>
      $composableBuilder(column: $table.newTotal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get snapshot =>
      $composableBuilder(column: $table.snapshot, builder: (column) => ColumnOrderings(column));
}

class $$RevisionsTableAnnotationComposer extends Composer<_$AppDatabase, $RevisionsTable> {
  $$RevisionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind => $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get docId => $composableBuilder(column: $table.docId, builder: (column) => column);

  GeneratedColumn<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get reason => $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get oldTotal =>
      $composableBuilder(column: $table.oldTotal, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Rational, String> get newTotal =>
      $composableBuilder(column: $table.newTotal, builder: (column) => column);

  GeneratedColumn<String> get snapshot => $composableBuilder(column: $table.snapshot, builder: (column) => column);
}

class $$RevisionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RevisionsTable,
          RevisionRow,
          $$RevisionsTableFilterComposer,
          $$RevisionsTableOrderingComposer,
          $$RevisionsTableAnnotationComposer,
          $$RevisionsTableCreateCompanionBuilder,
          $$RevisionsTableUpdateCompanionBuilder,
          (RevisionRow, BaseReferences<_$AppDatabase, $RevisionsTable, RevisionRow>),
          RevisionRow,
          PrefetchHooks Function()
        > {
  $$RevisionsTableTableManager(_$AppDatabase db, $RevisionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$RevisionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$RevisionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$RevisionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> docId = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<Rational> oldTotal = const Value.absent(),
                Value<Rational> newTotal = const Value.absent(),
                Value<String> snapshot = const Value.absent(),
              }) => RevisionsCompanion(
                id: id,
                kind: kind,
                docId: docId,
                at: at,
                reason: reason,
                oldTotal: oldTotal,
                newTotal: newTotal,
                snapshot: snapshot,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                required int docId,
                required DateTime at,
                Value<String> reason = const Value.absent(),
                required Rational oldTotal,
                required Rational newTotal,
                required String snapshot,
              }) => RevisionsCompanion.insert(
                id: id,
                kind: kind,
                docId: docId,
                at: at,
                reason: reason,
                oldTotal: oldTotal,
                newTotal: newTotal,
                snapshot: snapshot,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RevisionsTable, RevisionRow>(table),
                  BaseReferences<_$AppDatabase, $RevisionsTable, RevisionRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RevisionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RevisionsTable,
      RevisionRow,
      $$RevisionsTableFilterComposer,
      $$RevisionsTableOrderingComposer,
      $$RevisionsTableAnnotationComposer,
      $$RevisionsTableCreateCompanionBuilder,
      $$RevisionsTableUpdateCompanionBuilder,
      (RevisionRow, BaseReferences<_$AppDatabase, $RevisionsTable, RevisionRow>),
      RevisionRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$BusinessesTableTableManager get businesses => $$BusinessesTableTableManager(_db, _db.businesses);
  $$ItemsTableTableManager get items => $$ItemsTableTableManager(_db, _db.items);
  $$ItemConversionsTableTableManager get itemConversions =>
      $$ItemConversionsTableTableManager(_db, _db.itemConversions);
  $$SuppliersTableTableManager get suppliers => $$SuppliersTableTableManager(_db, _db.suppliers);
  $$FormulasTableTableManager get formulas => $$FormulasTableTableManager(_db, _db.formulas);
  $$FormulaLinesTableTableManager get formulaLines => $$FormulaLinesTableTableManager(_db, _db.formulaLines);
  $$FormulaDirectCostsTableTableManager get formulaDirectCosts =>
      $$FormulaDirectCostsTableTableManager(_db, _db.formulaDirectCosts);
  $$PurchaseBillsTableTableManager get purchaseBills => $$PurchaseBillsTableTableManager(_db, _db.purchaseBills);
  $$PurchaseBillLinesTableTableManager get purchaseBillLines =>
      $$PurchaseBillLinesTableTableManager(_db, _db.purchaseBillLines);
  $$PurchaseChargesTableTableManager get purchaseCharges =>
      $$PurchaseChargesTableTableManager(_db, _db.purchaseCharges);
  $$LotsTableTableManager get lots => $$LotsTableTableManager(_db, _db.lots);
  $$StockMovementsTableTableManager get stockMovements => $$StockMovementsTableTableManager(_db, _db.stockMovements);
  $$ProductionRunsTableTableManager get productionRuns => $$ProductionRunsTableTableManager(_db, _db.productionRuns);
  $$ProductionRunLinesTableTableManager get productionRunLines =>
      $$ProductionRunLinesTableTableManager(_db, _db.productionRunLines);
  $$CustomersTableTableManager get customers => $$CustomersTableTableManager(_db, _db.customers);
  $$SalesTableTableManager get sales => $$SalesTableTableManager(_db, _db.sales);
  $$SaleLinesTableTableManager get saleLines => $$SaleLinesTableTableManager(_db, _db.saleLines);
  $$PaymentsTableTableManager get payments => $$PaymentsTableTableManager(_db, _db.payments);
  $$ExpensesTableTableManager get expenses => $$ExpensesTableTableManager(_db, _db.expenses);
  $$SalesChannelsTableTableManager get salesChannels => $$SalesChannelsTableTableManager(_db, _db.salesChannels);
  $$CreditNotesTableTableManager get creditNotes => $$CreditNotesTableTableManager(_db, _db.creditNotes);
  $$CreditNoteLinesTableTableManager get creditNoteLines =>
      $$CreditNoteLinesTableTableManager(_db, _db.creditNoteLines);
  $$DebitNotesTableTableManager get debitNotes => $$DebitNotesTableTableManager(_db, _db.debitNotes);
  $$DebitNoteLinesTableTableManager get debitNoteLines => $$DebitNoteLinesTableTableManager(_db, _db.debitNoteLines);
  $$SupplierPaymentsTableTableManager get supplierPayments =>
      $$SupplierPaymentsTableTableManager(_db, _db.supplierPayments);
  $$RevisionsTableTableManager get revisions => $$RevisionsTableTableManager(_db, _db.revisions);
}
