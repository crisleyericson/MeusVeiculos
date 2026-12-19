// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'banco_local.dart';

// ignore_for_file: type=lint
class $VeiculosTable extends Veiculos with TableInfo<$VeiculosTable, Veiculo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VeiculosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _issuerMeta = const VerificationMeta('issuer');
  @override
  late final GeneratedColumn<String> issuer = GeneratedColumn<String>(
    'issuer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ativoMeta = const VerificationMeta('ativo');
  @override
  late final GeneratedColumn<bool> ativo = GeneratedColumn<bool>(
    'ativo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ativo" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _principalMeta = const VerificationMeta(
    'principal',
  );
  @override
  late final GeneratedColumn<bool> principal = GeneratedColumn<bool>(
    'principal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("principal" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _criadoEmMeta = const VerificationMeta(
    'criadoEm',
  );
  @override
  late final GeneratedColumn<DateTime> criadoEm = GeneratedColumn<DateTime>(
    'criado_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _atualizadoEmMeta = const VerificationMeta(
    'atualizadoEm',
  );
  @override
  late final GeneratedColumn<DateTime> atualizadoEm = GeneratedColumn<DateTime>(
    'atualizado_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _apelidoMeta = const VerificationMeta(
    'apelido',
  );
  @override
  late final GeneratedColumn<String> apelido = GeneratedColumn<String>(
    'apelido',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _marcaMeta = const VerificationMeta('marca');
  @override
  late final GeneratedColumn<String> marca = GeneratedColumn<String>(
    'marca',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modeloMeta = const VerificationMeta('modelo');
  @override
  late final GeneratedColumn<String> modelo = GeneratedColumn<String>(
    'modelo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _anoMeta = const VerificationMeta('ano');
  @override
  late final GeneratedColumn<int> ano = GeneratedColumn<int>(
    'ano',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _odometroInicialKmMeta = const VerificationMeta(
    'odometroInicialKm',
  );
  @override
  late final GeneratedColumn<int> odometroInicialKm = GeneratedColumn<int>(
    'odometro_inicial_km',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _placaNormalizadaMeta = const VerificationMeta(
    'placaNormalizada',
  );
  @override
  late final GeneratedColumn<String> placaNormalizada = GeneratedColumn<String>(
    'placa_normalizada',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    issuer,
    subject,
    ativo,
    principal,
    criadoEm,
    atualizadoEm,
    apelido,
    marca,
    modelo,
    ano,
    odometroInicialKm,
    placaNormalizada,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'veiculos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Veiculo> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('issuer')) {
      context.handle(
        _issuerMeta,
        issuer.isAcceptableOrUnknown(data['issuer']!, _issuerMeta),
      );
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    }
    if (data.containsKey('ativo')) {
      context.handle(
        _ativoMeta,
        ativo.isAcceptableOrUnknown(data['ativo']!, _ativoMeta),
      );
    }
    if (data.containsKey('principal')) {
      context.handle(
        _principalMeta,
        principal.isAcceptableOrUnknown(data['principal']!, _principalMeta),
      );
    }
    if (data.containsKey('criado_em')) {
      context.handle(
        _criadoEmMeta,
        criadoEm.isAcceptableOrUnknown(data['criado_em']!, _criadoEmMeta),
      );
    }
    if (data.containsKey('atualizado_em')) {
      context.handle(
        _atualizadoEmMeta,
        atualizadoEm.isAcceptableOrUnknown(
          data['atualizado_em']!,
          _atualizadoEmMeta,
        ),
      );
    }
    if (data.containsKey('apelido')) {
      context.handle(
        _apelidoMeta,
        apelido.isAcceptableOrUnknown(data['apelido']!, _apelidoMeta),
      );
    }
    if (data.containsKey('marca')) {
      context.handle(
        _marcaMeta,
        marca.isAcceptableOrUnknown(data['marca']!, _marcaMeta),
      );
    }
    if (data.containsKey('modelo')) {
      context.handle(
        _modeloMeta,
        modelo.isAcceptableOrUnknown(data['modelo']!, _modeloMeta),
      );
    }
    if (data.containsKey('ano')) {
      context.handle(
        _anoMeta,
        ano.isAcceptableOrUnknown(data['ano']!, _anoMeta),
      );
    }
    if (data.containsKey('odometro_inicial_km')) {
      context.handle(
        _odometroInicialKmMeta,
        odometroInicialKm.isAcceptableOrUnknown(
          data['odometro_inicial_km']!,
          _odometroInicialKmMeta,
        ),
      );
    }
    if (data.containsKey('placa_normalizada')) {
      context.handle(
        _placaNormalizadaMeta,
        placaNormalizada.isAcceptableOrUnknown(
          data['placa_normalizada']!,
          _placaNormalizadaMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Veiculo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Veiculo(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      issuer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}issuer'],
      ),
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      ),
      ativo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ativo'],
      )!,
      principal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}principal'],
      )!,
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      atualizadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}atualizado_em'],
      )!,
      apelido: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}apelido'],
      ),
      marca: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}marca'],
      ),
      modelo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}modelo'],
      ),
      ano: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ano'],
      ),
      odometroInicialKm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}odometro_inicial_km'],
      ),
      placaNormalizada: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}placa_normalizada'],
      ),
    );
  }

  @override
  $VeiculosTable createAlias(String alias) {
    return $VeiculosTable(attachedDatabase, alias);
  }
}

class Veiculo extends DataClass implements Insertable<Veiculo> {
  final String id;
  final String? issuer;
  final String? subject;
  final bool ativo;
  final bool principal;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final String? apelido;
  final String? marca;
  final String? modelo;
  final int? ano;
  final int? odometroInicialKm;
  final String? placaNormalizada;
  const Veiculo({
    required this.id,
    this.issuer,
    this.subject,
    required this.ativo,
    required this.principal,
    required this.criadoEm,
    required this.atualizadoEm,
    this.apelido,
    this.marca,
    this.modelo,
    this.ano,
    this.odometroInicialKm,
    this.placaNormalizada,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || issuer != null) {
      map['issuer'] = Variable<String>(issuer);
    }
    if (!nullToAbsent || subject != null) {
      map['subject'] = Variable<String>(subject);
    }
    map['ativo'] = Variable<bool>(ativo);
    map['principal'] = Variable<bool>(principal);
    map['criado_em'] = Variable<DateTime>(criadoEm);
    map['atualizado_em'] = Variable<DateTime>(atualizadoEm);
    if (!nullToAbsent || apelido != null) {
      map['apelido'] = Variable<String>(apelido);
    }
    if (!nullToAbsent || marca != null) {
      map['marca'] = Variable<String>(marca);
    }
    if (!nullToAbsent || modelo != null) {
      map['modelo'] = Variable<String>(modelo);
    }
    if (!nullToAbsent || ano != null) {
      map['ano'] = Variable<int>(ano);
    }
    if (!nullToAbsent || odometroInicialKm != null) {
      map['odometro_inicial_km'] = Variable<int>(odometroInicialKm);
    }
    if (!nullToAbsent || placaNormalizada != null) {
      map['placa_normalizada'] = Variable<String>(placaNormalizada);
    }
    return map;
  }

  VeiculosCompanion toCompanion(bool nullToAbsent) {
    return VeiculosCompanion(
      id: Value(id),
      issuer: issuer == null && nullToAbsent
          ? const Value.absent()
          : Value(issuer),
      subject: subject == null && nullToAbsent
          ? const Value.absent()
          : Value(subject),
      ativo: Value(ativo),
      principal: Value(principal),
      criadoEm: Value(criadoEm),
      atualizadoEm: Value(atualizadoEm),
      apelido: apelido == null && nullToAbsent
          ? const Value.absent()
          : Value(apelido),
      marca: marca == null && nullToAbsent
          ? const Value.absent()
          : Value(marca),
      modelo: modelo == null && nullToAbsent
          ? const Value.absent()
          : Value(modelo),
      ano: ano == null && nullToAbsent ? const Value.absent() : Value(ano),
      odometroInicialKm: odometroInicialKm == null && nullToAbsent
          ? const Value.absent()
          : Value(odometroInicialKm),
      placaNormalizada: placaNormalizada == null && nullToAbsent
          ? const Value.absent()
          : Value(placaNormalizada),
    );
  }

  factory Veiculo.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Veiculo(
      id: serializer.fromJson<String>(json['id']),
      issuer: serializer.fromJson<String?>(json['issuer']),
      subject: serializer.fromJson<String?>(json['subject']),
      ativo: serializer.fromJson<bool>(json['ativo']),
      principal: serializer.fromJson<bool>(json['principal']),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      atualizadoEm: serializer.fromJson<DateTime>(json['atualizadoEm']),
      apelido: serializer.fromJson<String?>(json['apelido']),
      marca: serializer.fromJson<String?>(json['marca']),
      modelo: serializer.fromJson<String?>(json['modelo']),
      ano: serializer.fromJson<int?>(json['ano']),
      odometroInicialKm: serializer.fromJson<int?>(json['odometroInicialKm']),
      placaNormalizada: serializer.fromJson<String?>(json['placaNormalizada']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'issuer': serializer.toJson<String?>(issuer),
      'subject': serializer.toJson<String?>(subject),
      'ativo': serializer.toJson<bool>(ativo),
      'principal': serializer.toJson<bool>(principal),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'atualizadoEm': serializer.toJson<DateTime>(atualizadoEm),
      'apelido': serializer.toJson<String?>(apelido),
      'marca': serializer.toJson<String?>(marca),
      'modelo': serializer.toJson<String?>(modelo),
      'ano': serializer.toJson<int?>(ano),
      'odometroInicialKm': serializer.toJson<int?>(odometroInicialKm),
      'placaNormalizada': serializer.toJson<String?>(placaNormalizada),
    };
  }

  Veiculo copyWith({
    String? id,
    Value<String?> issuer = const Value.absent(),
    Value<String?> subject = const Value.absent(),
    bool? ativo,
    bool? principal,
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    Value<String?> apelido = const Value.absent(),
    Value<String?> marca = const Value.absent(),
    Value<String?> modelo = const Value.absent(),
    Value<int?> ano = const Value.absent(),
    Value<int?> odometroInicialKm = const Value.absent(),
    Value<String?> placaNormalizada = const Value.absent(),
  }) => Veiculo(
    id: id ?? this.id,
    issuer: issuer.present ? issuer.value : this.issuer,
    subject: subject.present ? subject.value : this.subject,
    ativo: ativo ?? this.ativo,
    principal: principal ?? this.principal,
    criadoEm: criadoEm ?? this.criadoEm,
    atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    apelido: apelido.present ? apelido.value : this.apelido,
    marca: marca.present ? marca.value : this.marca,
    modelo: modelo.present ? modelo.value : this.modelo,
    ano: ano.present ? ano.value : this.ano,
    odometroInicialKm: odometroInicialKm.present
        ? odometroInicialKm.value
        : this.odometroInicialKm,
    placaNormalizada: placaNormalizada.present
        ? placaNormalizada.value
        : this.placaNormalizada,
  );
  Veiculo copyWithCompanion(VeiculosCompanion data) {
    return Veiculo(
      id: data.id.present ? data.id.value : this.id,
      issuer: data.issuer.present ? data.issuer.value : this.issuer,
      subject: data.subject.present ? data.subject.value : this.subject,
      ativo: data.ativo.present ? data.ativo.value : this.ativo,
      principal: data.principal.present ? data.principal.value : this.principal,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      atualizadoEm: data.atualizadoEm.present
          ? data.atualizadoEm.value
          : this.atualizadoEm,
      apelido: data.apelido.present ? data.apelido.value : this.apelido,
      marca: data.marca.present ? data.marca.value : this.marca,
      modelo: data.modelo.present ? data.modelo.value : this.modelo,
      ano: data.ano.present ? data.ano.value : this.ano,
      odometroInicialKm: data.odometroInicialKm.present
          ? data.odometroInicialKm.value
          : this.odometroInicialKm,
      placaNormalizada: data.placaNormalizada.present
          ? data.placaNormalizada.value
          : this.placaNormalizada,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Veiculo(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('ativo: $ativo, ')
          ..write('principal: $principal, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('apelido: $apelido, ')
          ..write('marca: $marca, ')
          ..write('modelo: $modelo, ')
          ..write('ano: $ano, ')
          ..write('odometroInicialKm: $odometroInicialKm, ')
          ..write('placaNormalizada: $placaNormalizada')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    issuer,
    subject,
    ativo,
    principal,
    criadoEm,
    atualizadoEm,
    apelido,
    marca,
    modelo,
    ano,
    odometroInicialKm,
    placaNormalizada,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Veiculo &&
          other.id == this.id &&
          other.issuer == this.issuer &&
          other.subject == this.subject &&
          other.ativo == this.ativo &&
          other.principal == this.principal &&
          other.criadoEm == this.criadoEm &&
          other.atualizadoEm == this.atualizadoEm &&
          other.apelido == this.apelido &&
          other.marca == this.marca &&
          other.modelo == this.modelo &&
          other.ano == this.ano &&
          other.odometroInicialKm == this.odometroInicialKm &&
          other.placaNormalizada == this.placaNormalizada);
}

class VeiculosCompanion extends UpdateCompanion<Veiculo> {
  final Value<String> id;
  final Value<String?> issuer;
  final Value<String?> subject;
  final Value<bool> ativo;
  final Value<bool> principal;
  final Value<DateTime> criadoEm;
  final Value<DateTime> atualizadoEm;
  final Value<String?> apelido;
  final Value<String?> marca;
  final Value<String?> modelo;
  final Value<int?> ano;
  final Value<int?> odometroInicialKm;
  final Value<String?> placaNormalizada;
  final Value<int> rowid;
  const VeiculosCompanion({
    this.id = const Value.absent(),
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.ativo = const Value.absent(),
    this.principal = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.apelido = const Value.absent(),
    this.marca = const Value.absent(),
    this.modelo = const Value.absent(),
    this.ano = const Value.absent(),
    this.odometroInicialKm = const Value.absent(),
    this.placaNormalizada = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VeiculosCompanion.insert({
    required String id,
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.ativo = const Value.absent(),
    this.principal = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.apelido = const Value.absent(),
    this.marca = const Value.absent(),
    this.modelo = const Value.absent(),
    this.ano = const Value.absent(),
    this.odometroInicialKm = const Value.absent(),
    this.placaNormalizada = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<Veiculo> custom({
    Expression<String>? id,
    Expression<String>? issuer,
    Expression<String>? subject,
    Expression<bool>? ativo,
    Expression<bool>? principal,
    Expression<DateTime>? criadoEm,
    Expression<DateTime>? atualizadoEm,
    Expression<String>? apelido,
    Expression<String>? marca,
    Expression<String>? modelo,
    Expression<int>? ano,
    Expression<int>? odometroInicialKm,
    Expression<String>? placaNormalizada,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (issuer != null) 'issuer': issuer,
      if (subject != null) 'subject': subject,
      if (ativo != null) 'ativo': ativo,
      if (principal != null) 'principal': principal,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (atualizadoEm != null) 'atualizado_em': atualizadoEm,
      if (apelido != null) 'apelido': apelido,
      if (marca != null) 'marca': marca,
      if (modelo != null) 'modelo': modelo,
      if (ano != null) 'ano': ano,
      if (odometroInicialKm != null) 'odometro_inicial_km': odometroInicialKm,
      if (placaNormalizada != null) 'placa_normalizada': placaNormalizada,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VeiculosCompanion copyWith({
    Value<String>? id,
    Value<String?>? issuer,
    Value<String?>? subject,
    Value<bool>? ativo,
    Value<bool>? principal,
    Value<DateTime>? criadoEm,
    Value<DateTime>? atualizadoEm,
    Value<String?>? apelido,
    Value<String?>? marca,
    Value<String?>? modelo,
    Value<int?>? ano,
    Value<int?>? odometroInicialKm,
    Value<String?>? placaNormalizada,
    Value<int>? rowid,
  }) {
    return VeiculosCompanion(
      id: id ?? this.id,
      issuer: issuer ?? this.issuer,
      subject: subject ?? this.subject,
      ativo: ativo ?? this.ativo,
      principal: principal ?? this.principal,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      apelido: apelido ?? this.apelido,
      marca: marca ?? this.marca,
      modelo: modelo ?? this.modelo,
      ano: ano ?? this.ano,
      odometroInicialKm: odometroInicialKm ?? this.odometroInicialKm,
      placaNormalizada: placaNormalizada ?? this.placaNormalizada,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (issuer.present) {
      map['issuer'] = Variable<String>(issuer.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (ativo.present) {
      map['ativo'] = Variable<bool>(ativo.value);
    }
    if (principal.present) {
      map['principal'] = Variable<bool>(principal.value);
    }
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (atualizadoEm.present) {
      map['atualizado_em'] = Variable<DateTime>(atualizadoEm.value);
    }
    if (apelido.present) {
      map['apelido'] = Variable<String>(apelido.value);
    }
    if (marca.present) {
      map['marca'] = Variable<String>(marca.value);
    }
    if (modelo.present) {
      map['modelo'] = Variable<String>(modelo.value);
    }
    if (ano.present) {
      map['ano'] = Variable<int>(ano.value);
    }
    if (odometroInicialKm.present) {
      map['odometro_inicial_km'] = Variable<int>(odometroInicialKm.value);
    }
    if (placaNormalizada.present) {
      map['placa_normalizada'] = Variable<String>(placaNormalizada.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VeiculosCompanion(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('ativo: $ativo, ')
          ..write('principal: $principal, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('apelido: $apelido, ')
          ..write('marca: $marca, ')
          ..write('modelo: $modelo, ')
          ..write('ano: $ano, ')
          ..write('odometroInicialKm: $odometroInicialKm, ')
          ..write('placaNormalizada: $placaNormalizada, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$BancoLocal extends GeneratedDatabase {
  _$BancoLocal(QueryExecutor e) : super(e);
  $BancoLocalManager get managers => $BancoLocalManager(this);
  late final $VeiculosTable veiculos = $VeiculosTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [veiculos];
}

typedef $$VeiculosTableCreateCompanionBuilder = VeiculosCompanion Function({
  required String id,
  Value<String?> issuer,
  Value<String?> subject,
  Value<bool> ativo,
  Value<bool> principal,
  Value<DateTime> criadoEm,
  Value<DateTime> atualizadoEm,
  Value<String?> apelido,
  Value<String?> marca,
  Value<String?> modelo,
  Value<int?> ano,
  Value<int?> odometroInicialKm,
  Value<String?> placaNormalizada,
  Value<int> rowid,
});
typedef $$VeiculosTableUpdateCompanionBuilder = VeiculosCompanion Function({
  Value<String> id,
  Value<String?> issuer,
  Value<String?> subject,
  Value<bool> ativo,
  Value<bool> principal,
  Value<DateTime> criadoEm,
  Value<DateTime> atualizadoEm,
  Value<String?> apelido,
  Value<String?> marca,
  Value<String?> modelo,
  Value<int?> ano,
  Value<int?> odometroInicialKm,
  Value<String?> placaNormalizada,
  Value<int> rowid,
});

class $$VeiculosTableFilterComposer
    extends Composer<_$BancoLocal, $VeiculosTable> {
  $$VeiculosTableFilterComposer({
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

  ColumnFilters<String> get issuer => $composableBuilder(
    column: $table.issuer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ativo => $composableBuilder(
    column: $table.ativo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get principal => $composableBuilder(
    column: $table.principal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get apelido => $composableBuilder(
    column: $table.apelido,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get marca => $composableBuilder(
    column: $table.marca,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelo => $composableBuilder(
    column: $table.modelo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ano => $composableBuilder(
    column: $table.ano,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get odometroInicialKm => $composableBuilder(
    column: $table.odometroInicialKm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get placaNormalizada => $composableBuilder(
    column: $table.placaNormalizada,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VeiculosTableOrderingComposer
    extends Composer<_$BancoLocal, $VeiculosTable> {
  $$VeiculosTableOrderingComposer({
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

  ColumnOrderings<String> get issuer => $composableBuilder(
    column: $table.issuer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ativo => $composableBuilder(
    column: $table.ativo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get principal => $composableBuilder(
    column: $table.principal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get apelido => $composableBuilder(
    column: $table.apelido,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get marca => $composableBuilder(
    column: $table.marca,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelo => $composableBuilder(
    column: $table.modelo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ano => $composableBuilder(
    column: $table.ano,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get odometroInicialKm => $composableBuilder(
    column: $table.odometroInicialKm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get placaNormalizada => $composableBuilder(
    column: $table.placaNormalizada,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VeiculosTableAnnotationComposer
    extends Composer<_$BancoLocal, $VeiculosTable> {
  $$VeiculosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get issuer =>
      $composableBuilder(column: $table.issuer, builder: (column) => column);

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<bool> get ativo =>
      $composableBuilder(column: $table.ativo, builder: (column) => column);

  GeneratedColumn<bool> get principal =>
      $composableBuilder(column: $table.principal, builder: (column) => column);

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get apelido =>
      $composableBuilder(column: $table.apelido, builder: (column) => column);

  GeneratedColumn<String> get marca =>
      $composableBuilder(column: $table.marca, builder: (column) => column);

  GeneratedColumn<String> get modelo =>
      $composableBuilder(column: $table.modelo, builder: (column) => column);

  GeneratedColumn<int> get ano =>
      $composableBuilder(column: $table.ano, builder: (column) => column);

  GeneratedColumn<int> get odometroInicialKm => $composableBuilder(
    column: $table.odometroInicialKm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get placaNormalizada => $composableBuilder(
    column: $table.placaNormalizada,
    builder: (column) => column,
  );
}

class $$VeiculosTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $VeiculosTable,
          Veiculo,
          $$VeiculosTableFilterComposer,
          $$VeiculosTableOrderingComposer,
          $$VeiculosTableAnnotationComposer,
          $$VeiculosTableCreateCompanionBuilder,
          $$VeiculosTableUpdateCompanionBuilder,
          (Veiculo, BaseReferences<_$BancoLocal, $VeiculosTable, Veiculo>),
          Veiculo,
          PrefetchHooks Function()
        > {
  $$VeiculosTableTableManager(_$BancoLocal db, $VeiculosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VeiculosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VeiculosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VeiculosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<bool> ativo = const Value.absent(),
                Value<bool> principal = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<String?> apelido = const Value.absent(),
                Value<String?> marca = const Value.absent(),
                Value<String?> modelo = const Value.absent(),
                Value<int?> ano = const Value.absent(),
                Value<int?> odometroInicialKm = const Value.absent(),
                Value<String?> placaNormalizada = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VeiculosCompanion(
                id: id,
                issuer: issuer,
                subject: subject,
                ativo: ativo,
                principal: principal,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                apelido: apelido,
                marca: marca,
                modelo: modelo,
                ano: ano,
                odometroInicialKm: odometroInicialKm,
                placaNormalizada: placaNormalizada,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<bool> ativo = const Value.absent(),
                Value<bool> principal = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<String?> apelido = const Value.absent(),
                Value<String?> marca = const Value.absent(),
                Value<String?> modelo = const Value.absent(),
                Value<int?> ano = const Value.absent(),
                Value<int?> odometroInicialKm = const Value.absent(),
                Value<String?> placaNormalizada = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VeiculosCompanion.insert(
                id: id,
                issuer: issuer,
                subject: subject,
                ativo: ativo,
                principal: principal,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                apelido: apelido,
                marca: marca,
                modelo: modelo,
                ano: ano,
                odometroInicialKm: odometroInicialKm,
                placaNormalizada: placaNormalizada,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VeiculosTable, Veiculo>(table),
                  BaseReferences<_$BancoLocal, $VeiculosTable, Veiculo>(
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

typedef $$VeiculosTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $VeiculosTable,
      Veiculo,
      $$VeiculosTableFilterComposer,
      $$VeiculosTableOrderingComposer,
      $$VeiculosTableAnnotationComposer,
      $$VeiculosTableCreateCompanionBuilder,
      $$VeiculosTableUpdateCompanionBuilder,
      (Veiculo, BaseReferences<_$BancoLocal, $VeiculosTable, Veiculo>),
      Veiculo,
      PrefetchHooks Function()
    >;

class $BancoLocalManager {
  final _$BancoLocal _db;
  $BancoLocalManager(this._db);
  $$VeiculosTableTableManager get veiculos =>
      $$VeiculosTableTableManager(_db, _db.veiculos);
}
