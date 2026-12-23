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
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  @override
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _capacidadeTanqueMlMeta =
      const VerificationMeta('capacidadeTanqueMl');
  @override
  late final GeneratedColumn<int> capacidadeTanqueMl = GeneratedColumn<int>(
    'capacidade_tanque_ml',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _capacidadeGnvMilesimosM3Meta =
      const VerificationMeta('capacidadeGnvMilesimosM3');
  @override
  late final GeneratedColumn<int> capacidadeGnvMilesimosM3 =
      GeneratedColumn<int>(
        'capacidade_gnv_milesimos_m3',
        aliasedName,
        true,
        type: DriftSqlType.int,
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
    tipo,
    capacidadeTanqueMl,
    capacidadeGnvMilesimosM3,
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
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    }
    if (data.containsKey('capacidade_tanque_ml')) {
      context.handle(
        _capacidadeTanqueMlMeta,
        capacidadeTanqueMl.isAcceptableOrUnknown(
          data['capacidade_tanque_ml']!,
          _capacidadeTanqueMlMeta,
        ),
      );
    }
    if (data.containsKey('capacidade_gnv_milesimos_m3')) {
      context.handle(
        _capacidadeGnvMilesimosM3Meta,
        capacidadeGnvMilesimosM3.isAcceptableOrUnknown(
          data['capacidade_gnv_milesimos_m3']!,
          _capacidadeGnvMilesimosM3Meta,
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
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      ),
      capacidadeTanqueMl: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capacidade_tanque_ml'],
      ),
      capacidadeGnvMilesimosM3: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capacidade_gnv_milesimos_m3'],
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
  final String? tipo;
  final int? capacidadeTanqueMl;
  final int? capacidadeGnvMilesimosM3;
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
    this.tipo,
    this.capacidadeTanqueMl,
    this.capacidadeGnvMilesimosM3,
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
    if (!nullToAbsent || tipo != null) {
      map['tipo'] = Variable<String>(tipo);
    }
    if (!nullToAbsent || capacidadeTanqueMl != null) {
      map['capacidade_tanque_ml'] = Variable<int>(capacidadeTanqueMl);
    }
    if (!nullToAbsent || capacidadeGnvMilesimosM3 != null) {
      map['capacidade_gnv_milesimos_m3'] = Variable<int>(
        capacidadeGnvMilesimosM3,
      );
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
      tipo: tipo == null && nullToAbsent ? const Value.absent() : Value(tipo),
      capacidadeTanqueMl: capacidadeTanqueMl == null && nullToAbsent
          ? const Value.absent()
          : Value(capacidadeTanqueMl),
      capacidadeGnvMilesimosM3: capacidadeGnvMilesimosM3 == null && nullToAbsent
          ? const Value.absent()
          : Value(capacidadeGnvMilesimosM3),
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
      tipo: serializer.fromJson<String?>(json['tipo']),
      capacidadeTanqueMl: serializer.fromJson<int?>(json['capacidadeTanqueMl']),
      capacidadeGnvMilesimosM3: serializer.fromJson<int?>(
        json['capacidadeGnvMilesimosM3'],
      ),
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
      'tipo': serializer.toJson<String?>(tipo),
      'capacidadeTanqueMl': serializer.toJson<int?>(capacidadeTanqueMl),
      'capacidadeGnvMilesimosM3': serializer.toJson<int?>(
        capacidadeGnvMilesimosM3,
      ),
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
    Value<String?> tipo = const Value.absent(),
    Value<int?> capacidadeTanqueMl = const Value.absent(),
    Value<int?> capacidadeGnvMilesimosM3 = const Value.absent(),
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
    tipo: tipo.present ? tipo.value : this.tipo,
    capacidadeTanqueMl: capacidadeTanqueMl.present
        ? capacidadeTanqueMl.value
        : this.capacidadeTanqueMl,
    capacidadeGnvMilesimosM3: capacidadeGnvMilesimosM3.present
        ? capacidadeGnvMilesimosM3.value
        : this.capacidadeGnvMilesimosM3,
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
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      capacidadeTanqueMl: data.capacidadeTanqueMl.present
          ? data.capacidadeTanqueMl.value
          : this.capacidadeTanqueMl,
      capacidadeGnvMilesimosM3: data.capacidadeGnvMilesimosM3.present
          ? data.capacidadeGnvMilesimosM3.value
          : this.capacidadeGnvMilesimosM3,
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
          ..write('placaNormalizada: $placaNormalizada, ')
          ..write('tipo: $tipo, ')
          ..write('capacidadeTanqueMl: $capacidadeTanqueMl, ')
          ..write('capacidadeGnvMilesimosM3: $capacidadeGnvMilesimosM3')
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
    tipo,
    capacidadeTanqueMl,
    capacidadeGnvMilesimosM3,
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
          other.placaNormalizada == this.placaNormalizada &&
          other.tipo == this.tipo &&
          other.capacidadeTanqueMl == this.capacidadeTanqueMl &&
          other.capacidadeGnvMilesimosM3 == this.capacidadeGnvMilesimosM3);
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
  final Value<String?> tipo;
  final Value<int?> capacidadeTanqueMl;
  final Value<int?> capacidadeGnvMilesimosM3;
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
    this.tipo = const Value.absent(),
    this.capacidadeTanqueMl = const Value.absent(),
    this.capacidadeGnvMilesimosM3 = const Value.absent(),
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
    this.tipo = const Value.absent(),
    this.capacidadeTanqueMl = const Value.absent(),
    this.capacidadeGnvMilesimosM3 = const Value.absent(),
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
    Expression<String>? tipo,
    Expression<int>? capacidadeTanqueMl,
    Expression<int>? capacidadeGnvMilesimosM3,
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
      if (tipo != null) 'tipo': tipo,
      if (capacidadeTanqueMl != null)
        'capacidade_tanque_ml': capacidadeTanqueMl,
      if (capacidadeGnvMilesimosM3 != null)
        'capacidade_gnv_milesimos_m3': capacidadeGnvMilesimosM3,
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
    Value<String?>? tipo,
    Value<int?>? capacidadeTanqueMl,
    Value<int?>? capacidadeGnvMilesimosM3,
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
      tipo: tipo ?? this.tipo,
      capacidadeTanqueMl: capacidadeTanqueMl ?? this.capacidadeTanqueMl,
      capacidadeGnvMilesimosM3:
          capacidadeGnvMilesimosM3 ?? this.capacidadeGnvMilesimosM3,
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
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (capacidadeTanqueMl.present) {
      map['capacidade_tanque_ml'] = Variable<int>(capacidadeTanqueMl.value);
    }
    if (capacidadeGnvMilesimosM3.present) {
      map['capacidade_gnv_milesimos_m3'] = Variable<int>(
        capacidadeGnvMilesimosM3.value,
      );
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
          ..write('tipo: $tipo, ')
          ..write('capacidadeTanqueMl: $capacidadeTanqueMl, ')
          ..write('capacidadeGnvMilesimosM3: $capacidadeGnvMilesimosM3, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VeiculoCombustiveisTable extends VeiculoCombustiveis
    with TableInfo<$VeiculoCombustiveisTable, CombustivelLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VeiculoCombustiveisTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _excluidoEmMeta = const VerificationMeta(
    'excluidoEm',
  );
  @override
  late final GeneratedColumn<DateTime> excluidoEm = GeneratedColumn<DateTime>(
    'excluido_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _veiculoIdMeta = const VerificationMeta(
    'veiculoId',
  );
  @override
  late final GeneratedColumn<String> veiculoId = GeneratedColumn<String>(
    'veiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _combustivelMeta = const VerificationMeta(
    'combustivel',
  );
  @override
  late final GeneratedColumn<String> combustivel = GeneratedColumn<String>(
    'combustivel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    combustivel,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'veiculo_combustiveis';
  @override
  VerificationContext validateIntegrity(
    Insertable<CombustivelLinha> instance, {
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
    if (data.containsKey('excluido_em')) {
      context.handle(
        _excluidoEmMeta,
        excluidoEm.isAcceptableOrUnknown(data['excluido_em']!, _excluidoEmMeta),
      );
    }
    if (data.containsKey('veiculo_id')) {
      context.handle(
        _veiculoIdMeta,
        veiculoId.isAcceptableOrUnknown(data['veiculo_id']!, _veiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_veiculoIdMeta);
    }
    if (data.containsKey('combustivel')) {
      context.handle(
        _combustivelMeta,
        combustivel.isAcceptableOrUnknown(
          data['combustivel']!,
          _combustivelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_combustivelMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CombustivelLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CombustivelLinha(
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
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      atualizadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}atualizado_em'],
      )!,
      excluidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}excluido_em'],
      ),
      veiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}veiculo_id'],
      )!,
      combustivel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}combustivel'],
      )!,
    );
  }

  @override
  $VeiculoCombustiveisTable createAlias(String alias) {
    return $VeiculoCombustiveisTable(attachedDatabase, alias);
  }
}

class CombustivelLinha extends DataClass
    implements Insertable<CombustivelLinha> {
  final String id;
  final String? issuer;
  final String? subject;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final DateTime? excluidoEm;
  final String veiculoId;
  final String combustivel;
  const CombustivelLinha({
    required this.id,
    this.issuer,
    this.subject,
    required this.criadoEm,
    required this.atualizadoEm,
    this.excluidoEm,
    required this.veiculoId,
    required this.combustivel,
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
    map['criado_em'] = Variable<DateTime>(criadoEm);
    map['atualizado_em'] = Variable<DateTime>(atualizadoEm);
    if (!nullToAbsent || excluidoEm != null) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm);
    }
    map['veiculo_id'] = Variable<String>(veiculoId);
    map['combustivel'] = Variable<String>(combustivel);
    return map;
  }

  VeiculoCombustiveisCompanion toCompanion(bool nullToAbsent) {
    return VeiculoCombustiveisCompanion(
      id: Value(id),
      issuer: issuer == null && nullToAbsent
          ? const Value.absent()
          : Value(issuer),
      subject: subject == null && nullToAbsent
          ? const Value.absent()
          : Value(subject),
      criadoEm: Value(criadoEm),
      atualizadoEm: Value(atualizadoEm),
      excluidoEm: excluidoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(excluidoEm),
      veiculoId: Value(veiculoId),
      combustivel: Value(combustivel),
    );
  }

  factory CombustivelLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CombustivelLinha(
      id: serializer.fromJson<String>(json['id']),
      issuer: serializer.fromJson<String?>(json['issuer']),
      subject: serializer.fromJson<String?>(json['subject']),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      atualizadoEm: serializer.fromJson<DateTime>(json['atualizadoEm']),
      excluidoEm: serializer.fromJson<DateTime?>(json['excluidoEm']),
      veiculoId: serializer.fromJson<String>(json['veiculoId']),
      combustivel: serializer.fromJson<String>(json['combustivel']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'issuer': serializer.toJson<String?>(issuer),
      'subject': serializer.toJson<String?>(subject),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'atualizadoEm': serializer.toJson<DateTime>(atualizadoEm),
      'excluidoEm': serializer.toJson<DateTime?>(excluidoEm),
      'veiculoId': serializer.toJson<String>(veiculoId),
      'combustivel': serializer.toJson<String>(combustivel),
    };
  }

  CombustivelLinha copyWith({
    String? id,
    Value<String?> issuer = const Value.absent(),
    Value<String?> subject = const Value.absent(),
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    Value<DateTime?> excluidoEm = const Value.absent(),
    String? veiculoId,
    String? combustivel,
  }) => CombustivelLinha(
    id: id ?? this.id,
    issuer: issuer.present ? issuer.value : this.issuer,
    subject: subject.present ? subject.value : this.subject,
    criadoEm: criadoEm ?? this.criadoEm,
    atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    excluidoEm: excluidoEm.present ? excluidoEm.value : this.excluidoEm,
    veiculoId: veiculoId ?? this.veiculoId,
    combustivel: combustivel ?? this.combustivel,
  );
  CombustivelLinha copyWithCompanion(VeiculoCombustiveisCompanion data) {
    return CombustivelLinha(
      id: data.id.present ? data.id.value : this.id,
      issuer: data.issuer.present ? data.issuer.value : this.issuer,
      subject: data.subject.present ? data.subject.value : this.subject,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      atualizadoEm: data.atualizadoEm.present
          ? data.atualizadoEm.value
          : this.atualizadoEm,
      excluidoEm: data.excluidoEm.present
          ? data.excluidoEm.value
          : this.excluidoEm,
      veiculoId: data.veiculoId.present ? data.veiculoId.value : this.veiculoId,
      combustivel: data.combustivel.present
          ? data.combustivel.value
          : this.combustivel,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CombustivelLinha(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('combustivel: $combustivel')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    combustivel,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CombustivelLinha &&
          other.id == this.id &&
          other.issuer == this.issuer &&
          other.subject == this.subject &&
          other.criadoEm == this.criadoEm &&
          other.atualizadoEm == this.atualizadoEm &&
          other.excluidoEm == this.excluidoEm &&
          other.veiculoId == this.veiculoId &&
          other.combustivel == this.combustivel);
}

class VeiculoCombustiveisCompanion extends UpdateCompanion<CombustivelLinha> {
  final Value<String> id;
  final Value<String?> issuer;
  final Value<String?> subject;
  final Value<DateTime> criadoEm;
  final Value<DateTime> atualizadoEm;
  final Value<DateTime?> excluidoEm;
  final Value<String> veiculoId;
  final Value<String> combustivel;
  final Value<int> rowid;
  const VeiculoCombustiveisCompanion({
    this.id = const Value.absent(),
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    this.veiculoId = const Value.absent(),
    this.combustivel = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VeiculoCombustiveisCompanion.insert({
    required String id,
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    required String veiculoId,
    required String combustivel,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       veiculoId = Value(veiculoId),
       combustivel = Value(combustivel);
  static Insertable<CombustivelLinha> custom({
    Expression<String>? id,
    Expression<String>? issuer,
    Expression<String>? subject,
    Expression<DateTime>? criadoEm,
    Expression<DateTime>? atualizadoEm,
    Expression<DateTime>? excluidoEm,
    Expression<String>? veiculoId,
    Expression<String>? combustivel,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (issuer != null) 'issuer': issuer,
      if (subject != null) 'subject': subject,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (atualizadoEm != null) 'atualizado_em': atualizadoEm,
      if (excluidoEm != null) 'excluido_em': excluidoEm,
      if (veiculoId != null) 'veiculo_id': veiculoId,
      if (combustivel != null) 'combustivel': combustivel,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VeiculoCombustiveisCompanion copyWith({
    Value<String>? id,
    Value<String?>? issuer,
    Value<String?>? subject,
    Value<DateTime>? criadoEm,
    Value<DateTime>? atualizadoEm,
    Value<DateTime?>? excluidoEm,
    Value<String>? veiculoId,
    Value<String>? combustivel,
    Value<int>? rowid,
  }) {
    return VeiculoCombustiveisCompanion(
      id: id ?? this.id,
      issuer: issuer ?? this.issuer,
      subject: subject ?? this.subject,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      excluidoEm: excluidoEm ?? this.excluidoEm,
      veiculoId: veiculoId ?? this.veiculoId,
      combustivel: combustivel ?? this.combustivel,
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
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (atualizadoEm.present) {
      map['atualizado_em'] = Variable<DateTime>(atualizadoEm.value);
    }
    if (excluidoEm.present) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm.value);
    }
    if (veiculoId.present) {
      map['veiculo_id'] = Variable<String>(veiculoId.value);
    }
    if (combustivel.present) {
      map['combustivel'] = Variable<String>(combustivel.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VeiculoCombustiveisCompanion(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('combustivel: $combustivel, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LeiturasOdometroTable extends LeiturasOdometro
    with TableInfo<$LeiturasOdometroTable, LeituraLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LeiturasOdometroTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _excluidoEmMeta = const VerificationMeta(
    'excluidoEm',
  );
  @override
  late final GeneratedColumn<DateTime> excluidoEm = GeneratedColumn<DateTime>(
    'excluido_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _veiculoIdMeta = const VerificationMeta(
    'veiculoId',
  );
  @override
  late final GeneratedColumn<String> veiculoId = GeneratedColumn<String>(
    'veiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataHoraMeta = const VerificationMeta(
    'dataHora',
  );
  @override
  late final GeneratedColumn<DateTime> dataHora = GeneratedColumn<DateTime>(
    'data_hora',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kmMeta = const VerificationMeta('km');
  @override
  late final GeneratedColumn<int> km = GeneratedColumn<int>(
    'km',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _origemMeta = const VerificationMeta('origem');
  @override
  late final GeneratedColumn<String> origem = GeneratedColumn<String>(
    'origem',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _abastecimentoIdMeta = const VerificationMeta(
    'abastecimentoId',
  );
  @override
  late final GeneratedColumn<String> abastecimentoId = GeneratedColumn<String>(
    'abastecimento_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _manutencaoIdMeta = const VerificationMeta(
    'manutencaoId',
  );
  @override
  late final GeneratedColumn<String> manutencaoId = GeneratedColumn<String>(
    'manutencao_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _despesaIdMeta = const VerificationMeta(
    'despesaId',
  );
  @override
  late final GeneratedColumn<String> despesaId = GeneratedColumn<String>(
    'despesa_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _motivoCorrecaoMeta = const VerificationMeta(
    'motivoCorrecao',
  );
  @override
  late final GeneratedColumn<String> motivoCorrecao = GeneratedColumn<String>(
    'motivo_correcao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _observacaoMeta = const VerificationMeta(
    'observacao',
  );
  @override
  late final GeneratedColumn<String> observacao = GeneratedColumn<String>(
    'observacao',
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
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    dataHora,
    km,
    origem,
    abastecimentoId,
    manutencaoId,
    despesaId,
    motivoCorrecao,
    observacao,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'leituras_odometro';
  @override
  VerificationContext validateIntegrity(
    Insertable<LeituraLinha> instance, {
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
    if (data.containsKey('excluido_em')) {
      context.handle(
        _excluidoEmMeta,
        excluidoEm.isAcceptableOrUnknown(data['excluido_em']!, _excluidoEmMeta),
      );
    }
    if (data.containsKey('veiculo_id')) {
      context.handle(
        _veiculoIdMeta,
        veiculoId.isAcceptableOrUnknown(data['veiculo_id']!, _veiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_veiculoIdMeta);
    }
    if (data.containsKey('data_hora')) {
      context.handle(
        _dataHoraMeta,
        dataHora.isAcceptableOrUnknown(data['data_hora']!, _dataHoraMeta),
      );
    } else if (isInserting) {
      context.missing(_dataHoraMeta);
    }
    if (data.containsKey('km')) {
      context.handle(_kmMeta, km.isAcceptableOrUnknown(data['km']!, _kmMeta));
    } else if (isInserting) {
      context.missing(_kmMeta);
    }
    if (data.containsKey('origem')) {
      context.handle(
        _origemMeta,
        origem.isAcceptableOrUnknown(data['origem']!, _origemMeta),
      );
    } else if (isInserting) {
      context.missing(_origemMeta);
    }
    if (data.containsKey('abastecimento_id')) {
      context.handle(
        _abastecimentoIdMeta,
        abastecimentoId.isAcceptableOrUnknown(
          data['abastecimento_id']!,
          _abastecimentoIdMeta,
        ),
      );
    }
    if (data.containsKey('manutencao_id')) {
      context.handle(
        _manutencaoIdMeta,
        manutencaoId.isAcceptableOrUnknown(
          data['manutencao_id']!,
          _manutencaoIdMeta,
        ),
      );
    }
    if (data.containsKey('despesa_id')) {
      context.handle(
        _despesaIdMeta,
        despesaId.isAcceptableOrUnknown(data['despesa_id']!, _despesaIdMeta),
      );
    }
    if (data.containsKey('motivo_correcao')) {
      context.handle(
        _motivoCorrecaoMeta,
        motivoCorrecao.isAcceptableOrUnknown(
          data['motivo_correcao']!,
          _motivoCorrecaoMeta,
        ),
      );
    }
    if (data.containsKey('observacao')) {
      context.handle(
        _observacaoMeta,
        observacao.isAcceptableOrUnknown(data['observacao']!, _observacaoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LeituraLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LeituraLinha(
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
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      atualizadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}atualizado_em'],
      )!,
      excluidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}excluido_em'],
      ),
      veiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}veiculo_id'],
      )!,
      dataHora: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data_hora'],
      )!,
      km: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}km'],
      )!,
      origem: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origem'],
      )!,
      abastecimentoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}abastecimento_id'],
      ),
      manutencaoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}manutencao_id'],
      ),
      despesaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}despesa_id'],
      ),
      motivoCorrecao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}motivo_correcao'],
      ),
      observacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao'],
      ),
    );
  }

  @override
  $LeiturasOdometroTable createAlias(String alias) {
    return $LeiturasOdometroTable(attachedDatabase, alias);
  }
}

class LeituraLinha extends DataClass implements Insertable<LeituraLinha> {
  final String id;
  final String? issuer;
  final String? subject;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final DateTime? excluidoEm;
  final String veiculoId;
  final DateTime dataHora;
  final int km;

  /// `inicial`, `avulsa`, `abastecimento`, `manutencao` ou `despesa`.
  final String origem;
  final String? abastecimentoId;

  /// Leitura gerada por uma manutenção (schema 6).
  final String? manutencaoId;

  /// Leitura gerada por uma despesa (schema 8). No máximo uma ativa por
  /// despesa (índice parcial em `BancoLocal`).
  final String? despesaId;
  final String? motivoCorrecao;
  final String? observacao;
  const LeituraLinha({
    required this.id,
    this.issuer,
    this.subject,
    required this.criadoEm,
    required this.atualizadoEm,
    this.excluidoEm,
    required this.veiculoId,
    required this.dataHora,
    required this.km,
    required this.origem,
    this.abastecimentoId,
    this.manutencaoId,
    this.despesaId,
    this.motivoCorrecao,
    this.observacao,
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
    map['criado_em'] = Variable<DateTime>(criadoEm);
    map['atualizado_em'] = Variable<DateTime>(atualizadoEm);
    if (!nullToAbsent || excluidoEm != null) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm);
    }
    map['veiculo_id'] = Variable<String>(veiculoId);
    map['data_hora'] = Variable<DateTime>(dataHora);
    map['km'] = Variable<int>(km);
    map['origem'] = Variable<String>(origem);
    if (!nullToAbsent || abastecimentoId != null) {
      map['abastecimento_id'] = Variable<String>(abastecimentoId);
    }
    if (!nullToAbsent || manutencaoId != null) {
      map['manutencao_id'] = Variable<String>(manutencaoId);
    }
    if (!nullToAbsent || despesaId != null) {
      map['despesa_id'] = Variable<String>(despesaId);
    }
    if (!nullToAbsent || motivoCorrecao != null) {
      map['motivo_correcao'] = Variable<String>(motivoCorrecao);
    }
    if (!nullToAbsent || observacao != null) {
      map['observacao'] = Variable<String>(observacao);
    }
    return map;
  }

  LeiturasOdometroCompanion toCompanion(bool nullToAbsent) {
    return LeiturasOdometroCompanion(
      id: Value(id),
      issuer: issuer == null && nullToAbsent
          ? const Value.absent()
          : Value(issuer),
      subject: subject == null && nullToAbsent
          ? const Value.absent()
          : Value(subject),
      criadoEm: Value(criadoEm),
      atualizadoEm: Value(atualizadoEm),
      excluidoEm: excluidoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(excluidoEm),
      veiculoId: Value(veiculoId),
      dataHora: Value(dataHora),
      km: Value(km),
      origem: Value(origem),
      abastecimentoId: abastecimentoId == null && nullToAbsent
          ? const Value.absent()
          : Value(abastecimentoId),
      manutencaoId: manutencaoId == null && nullToAbsent
          ? const Value.absent()
          : Value(manutencaoId),
      despesaId: despesaId == null && nullToAbsent
          ? const Value.absent()
          : Value(despesaId),
      motivoCorrecao: motivoCorrecao == null && nullToAbsent
          ? const Value.absent()
          : Value(motivoCorrecao),
      observacao: observacao == null && nullToAbsent
          ? const Value.absent()
          : Value(observacao),
    );
  }

  factory LeituraLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LeituraLinha(
      id: serializer.fromJson<String>(json['id']),
      issuer: serializer.fromJson<String?>(json['issuer']),
      subject: serializer.fromJson<String?>(json['subject']),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      atualizadoEm: serializer.fromJson<DateTime>(json['atualizadoEm']),
      excluidoEm: serializer.fromJson<DateTime?>(json['excluidoEm']),
      veiculoId: serializer.fromJson<String>(json['veiculoId']),
      dataHora: serializer.fromJson<DateTime>(json['dataHora']),
      km: serializer.fromJson<int>(json['km']),
      origem: serializer.fromJson<String>(json['origem']),
      abastecimentoId: serializer.fromJson<String?>(json['abastecimentoId']),
      manutencaoId: serializer.fromJson<String?>(json['manutencaoId']),
      despesaId: serializer.fromJson<String?>(json['despesaId']),
      motivoCorrecao: serializer.fromJson<String?>(json['motivoCorrecao']),
      observacao: serializer.fromJson<String?>(json['observacao']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'issuer': serializer.toJson<String?>(issuer),
      'subject': serializer.toJson<String?>(subject),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'atualizadoEm': serializer.toJson<DateTime>(atualizadoEm),
      'excluidoEm': serializer.toJson<DateTime?>(excluidoEm),
      'veiculoId': serializer.toJson<String>(veiculoId),
      'dataHora': serializer.toJson<DateTime>(dataHora),
      'km': serializer.toJson<int>(km),
      'origem': serializer.toJson<String>(origem),
      'abastecimentoId': serializer.toJson<String?>(abastecimentoId),
      'manutencaoId': serializer.toJson<String?>(manutencaoId),
      'despesaId': serializer.toJson<String?>(despesaId),
      'motivoCorrecao': serializer.toJson<String?>(motivoCorrecao),
      'observacao': serializer.toJson<String?>(observacao),
    };
  }

  LeituraLinha copyWith({
    String? id,
    Value<String?> issuer = const Value.absent(),
    Value<String?> subject = const Value.absent(),
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    Value<DateTime?> excluidoEm = const Value.absent(),
    String? veiculoId,
    DateTime? dataHora,
    int? km,
    String? origem,
    Value<String?> abastecimentoId = const Value.absent(),
    Value<String?> manutencaoId = const Value.absent(),
    Value<String?> despesaId = const Value.absent(),
    Value<String?> motivoCorrecao = const Value.absent(),
    Value<String?> observacao = const Value.absent(),
  }) => LeituraLinha(
    id: id ?? this.id,
    issuer: issuer.present ? issuer.value : this.issuer,
    subject: subject.present ? subject.value : this.subject,
    criadoEm: criadoEm ?? this.criadoEm,
    atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    excluidoEm: excluidoEm.present ? excluidoEm.value : this.excluidoEm,
    veiculoId: veiculoId ?? this.veiculoId,
    dataHora: dataHora ?? this.dataHora,
    km: km ?? this.km,
    origem: origem ?? this.origem,
    abastecimentoId: abastecimentoId.present
        ? abastecimentoId.value
        : this.abastecimentoId,
    manutencaoId: manutencaoId.present ? manutencaoId.value : this.manutencaoId,
    despesaId: despesaId.present ? despesaId.value : this.despesaId,
    motivoCorrecao: motivoCorrecao.present
        ? motivoCorrecao.value
        : this.motivoCorrecao,
    observacao: observacao.present ? observacao.value : this.observacao,
  );
  LeituraLinha copyWithCompanion(LeiturasOdometroCompanion data) {
    return LeituraLinha(
      id: data.id.present ? data.id.value : this.id,
      issuer: data.issuer.present ? data.issuer.value : this.issuer,
      subject: data.subject.present ? data.subject.value : this.subject,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      atualizadoEm: data.atualizadoEm.present
          ? data.atualizadoEm.value
          : this.atualizadoEm,
      excluidoEm: data.excluidoEm.present
          ? data.excluidoEm.value
          : this.excluidoEm,
      veiculoId: data.veiculoId.present ? data.veiculoId.value : this.veiculoId,
      dataHora: data.dataHora.present ? data.dataHora.value : this.dataHora,
      km: data.km.present ? data.km.value : this.km,
      origem: data.origem.present ? data.origem.value : this.origem,
      abastecimentoId: data.abastecimentoId.present
          ? data.abastecimentoId.value
          : this.abastecimentoId,
      manutencaoId: data.manutencaoId.present
          ? data.manutencaoId.value
          : this.manutencaoId,
      despesaId: data.despesaId.present ? data.despesaId.value : this.despesaId,
      motivoCorrecao: data.motivoCorrecao.present
          ? data.motivoCorrecao.value
          : this.motivoCorrecao,
      observacao: data.observacao.present
          ? data.observacao.value
          : this.observacao,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LeituraLinha(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('dataHora: $dataHora, ')
          ..write('km: $km, ')
          ..write('origem: $origem, ')
          ..write('abastecimentoId: $abastecimentoId, ')
          ..write('manutencaoId: $manutencaoId, ')
          ..write('despesaId: $despesaId, ')
          ..write('motivoCorrecao: $motivoCorrecao, ')
          ..write('observacao: $observacao')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    dataHora,
    km,
    origem,
    abastecimentoId,
    manutencaoId,
    despesaId,
    motivoCorrecao,
    observacao,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LeituraLinha &&
          other.id == this.id &&
          other.issuer == this.issuer &&
          other.subject == this.subject &&
          other.criadoEm == this.criadoEm &&
          other.atualizadoEm == this.atualizadoEm &&
          other.excluidoEm == this.excluidoEm &&
          other.veiculoId == this.veiculoId &&
          other.dataHora == this.dataHora &&
          other.km == this.km &&
          other.origem == this.origem &&
          other.abastecimentoId == this.abastecimentoId &&
          other.manutencaoId == this.manutencaoId &&
          other.despesaId == this.despesaId &&
          other.motivoCorrecao == this.motivoCorrecao &&
          other.observacao == this.observacao);
}

class LeiturasOdometroCompanion extends UpdateCompanion<LeituraLinha> {
  final Value<String> id;
  final Value<String?> issuer;
  final Value<String?> subject;
  final Value<DateTime> criadoEm;
  final Value<DateTime> atualizadoEm;
  final Value<DateTime?> excluidoEm;
  final Value<String> veiculoId;
  final Value<DateTime> dataHora;
  final Value<int> km;
  final Value<String> origem;
  final Value<String?> abastecimentoId;
  final Value<String?> manutencaoId;
  final Value<String?> despesaId;
  final Value<String?> motivoCorrecao;
  final Value<String?> observacao;
  final Value<int> rowid;
  const LeiturasOdometroCompanion({
    this.id = const Value.absent(),
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    this.veiculoId = const Value.absent(),
    this.dataHora = const Value.absent(),
    this.km = const Value.absent(),
    this.origem = const Value.absent(),
    this.abastecimentoId = const Value.absent(),
    this.manutencaoId = const Value.absent(),
    this.despesaId = const Value.absent(),
    this.motivoCorrecao = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LeiturasOdometroCompanion.insert({
    required String id,
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    required String veiculoId,
    required DateTime dataHora,
    required int km,
    required String origem,
    this.abastecimentoId = const Value.absent(),
    this.manutencaoId = const Value.absent(),
    this.despesaId = const Value.absent(),
    this.motivoCorrecao = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       veiculoId = Value(veiculoId),
       dataHora = Value(dataHora),
       km = Value(km),
       origem = Value(origem);
  static Insertable<LeituraLinha> custom({
    Expression<String>? id,
    Expression<String>? issuer,
    Expression<String>? subject,
    Expression<DateTime>? criadoEm,
    Expression<DateTime>? atualizadoEm,
    Expression<DateTime>? excluidoEm,
    Expression<String>? veiculoId,
    Expression<DateTime>? dataHora,
    Expression<int>? km,
    Expression<String>? origem,
    Expression<String>? abastecimentoId,
    Expression<String>? manutencaoId,
    Expression<String>? despesaId,
    Expression<String>? motivoCorrecao,
    Expression<String>? observacao,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (issuer != null) 'issuer': issuer,
      if (subject != null) 'subject': subject,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (atualizadoEm != null) 'atualizado_em': atualizadoEm,
      if (excluidoEm != null) 'excluido_em': excluidoEm,
      if (veiculoId != null) 'veiculo_id': veiculoId,
      if (dataHora != null) 'data_hora': dataHora,
      if (km != null) 'km': km,
      if (origem != null) 'origem': origem,
      if (abastecimentoId != null) 'abastecimento_id': abastecimentoId,
      if (manutencaoId != null) 'manutencao_id': manutencaoId,
      if (despesaId != null) 'despesa_id': despesaId,
      if (motivoCorrecao != null) 'motivo_correcao': motivoCorrecao,
      if (observacao != null) 'observacao': observacao,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LeiturasOdometroCompanion copyWith({
    Value<String>? id,
    Value<String?>? issuer,
    Value<String?>? subject,
    Value<DateTime>? criadoEm,
    Value<DateTime>? atualizadoEm,
    Value<DateTime?>? excluidoEm,
    Value<String>? veiculoId,
    Value<DateTime>? dataHora,
    Value<int>? km,
    Value<String>? origem,
    Value<String?>? abastecimentoId,
    Value<String?>? manutencaoId,
    Value<String?>? despesaId,
    Value<String?>? motivoCorrecao,
    Value<String?>? observacao,
    Value<int>? rowid,
  }) {
    return LeiturasOdometroCompanion(
      id: id ?? this.id,
      issuer: issuer ?? this.issuer,
      subject: subject ?? this.subject,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      excluidoEm: excluidoEm ?? this.excluidoEm,
      veiculoId: veiculoId ?? this.veiculoId,
      dataHora: dataHora ?? this.dataHora,
      km: km ?? this.km,
      origem: origem ?? this.origem,
      abastecimentoId: abastecimentoId ?? this.abastecimentoId,
      manutencaoId: manutencaoId ?? this.manutencaoId,
      despesaId: despesaId ?? this.despesaId,
      motivoCorrecao: motivoCorrecao ?? this.motivoCorrecao,
      observacao: observacao ?? this.observacao,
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
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (atualizadoEm.present) {
      map['atualizado_em'] = Variable<DateTime>(atualizadoEm.value);
    }
    if (excluidoEm.present) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm.value);
    }
    if (veiculoId.present) {
      map['veiculo_id'] = Variable<String>(veiculoId.value);
    }
    if (dataHora.present) {
      map['data_hora'] = Variable<DateTime>(dataHora.value);
    }
    if (km.present) {
      map['km'] = Variable<int>(km.value);
    }
    if (origem.present) {
      map['origem'] = Variable<String>(origem.value);
    }
    if (abastecimentoId.present) {
      map['abastecimento_id'] = Variable<String>(abastecimentoId.value);
    }
    if (manutencaoId.present) {
      map['manutencao_id'] = Variable<String>(manutencaoId.value);
    }
    if (despesaId.present) {
      map['despesa_id'] = Variable<String>(despesaId.value);
    }
    if (motivoCorrecao.present) {
      map['motivo_correcao'] = Variable<String>(motivoCorrecao.value);
    }
    if (observacao.present) {
      map['observacao'] = Variable<String>(observacao.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LeiturasOdometroCompanion(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('dataHora: $dataHora, ')
          ..write('km: $km, ')
          ..write('origem: $origem, ')
          ..write('abastecimentoId: $abastecimentoId, ')
          ..write('manutencaoId: $manutencaoId, ')
          ..write('despesaId: $despesaId, ')
          ..write('motivoCorrecao: $motivoCorrecao, ')
          ..write('observacao: $observacao, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AbastecimentosTable extends Abastecimentos
    with TableInfo<$AbastecimentosTable, AbastecimentoLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AbastecimentosTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _excluidoEmMeta = const VerificationMeta(
    'excluidoEm',
  );
  @override
  late final GeneratedColumn<DateTime> excluidoEm = GeneratedColumn<DateTime>(
    'excluido_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _veiculoIdMeta = const VerificationMeta(
    'veiculoId',
  );
  @override
  late final GeneratedColumn<String> veiculoId = GeneratedColumn<String>(
    'veiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataHoraMeta = const VerificationMeta(
    'dataHora',
  );
  @override
  late final GeneratedColumn<DateTime> dataHora = GeneratedColumn<DateTime>(
    'data_hora',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _combustivelMeta = const VerificationMeta(
    'combustivel',
  );
  @override
  late final GeneratedColumn<String> combustivel = GeneratedColumn<String>(
    'combustivel',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantidadeMilesimosMeta =
      const VerificationMeta('quantidadeMilesimos');
  @override
  late final GeneratedColumn<int> quantidadeMilesimos = GeneratedColumn<int>(
    'quantidade_milesimos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _precoMilesimosMeta = const VerificationMeta(
    'precoMilesimos',
  );
  @override
  late final GeneratedColumn<int> precoMilesimos = GeneratedColumn<int>(
    'preco_milesimos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalCentavosMeta = const VerificationMeta(
    'totalCentavos',
  );
  @override
  late final GeneratedColumn<int> totalCentavos = GeneratedColumn<int>(
    'total_centavos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tanqueCheioMeta = const VerificationMeta(
    'tanqueCheio',
  );
  @override
  late final GeneratedColumn<bool> tanqueCheio = GeneratedColumn<bool>(
    'tanque_cheio',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("tanque_cheio" IN (0, 1))',
    ),
  );
  static const VerificationMeta _esqueceuAnteriorMeta = const VerificationMeta(
    'esqueceuAnterior',
  );
  @override
  late final GeneratedColumn<bool> esqueceuAnterior = GeneratedColumn<bool>(
    'esqueceu_anterior',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("esqueceu_anterior" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _postoIdMeta = const VerificationMeta(
    'postoId',
  );
  @override
  late final GeneratedColumn<String> postoId = GeneratedColumn<String>(
    'posto_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _observacaoMeta = const VerificationMeta(
    'observacao',
  );
  @override
  late final GeneratedColumn<String> observacao = GeneratedColumn<String>(
    'observacao',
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
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    dataHora,
    combustivel,
    quantidadeMilesimos,
    precoMilesimos,
    totalCentavos,
    tanqueCheio,
    esqueceuAnterior,
    postoId,
    observacao,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'abastecimentos';
  @override
  VerificationContext validateIntegrity(
    Insertable<AbastecimentoLinha> instance, {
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
    if (data.containsKey('excluido_em')) {
      context.handle(
        _excluidoEmMeta,
        excluidoEm.isAcceptableOrUnknown(data['excluido_em']!, _excluidoEmMeta),
      );
    }
    if (data.containsKey('veiculo_id')) {
      context.handle(
        _veiculoIdMeta,
        veiculoId.isAcceptableOrUnknown(data['veiculo_id']!, _veiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_veiculoIdMeta);
    }
    if (data.containsKey('data_hora')) {
      context.handle(
        _dataHoraMeta,
        dataHora.isAcceptableOrUnknown(data['data_hora']!, _dataHoraMeta),
      );
    } else if (isInserting) {
      context.missing(_dataHoraMeta);
    }
    if (data.containsKey('combustivel')) {
      context.handle(
        _combustivelMeta,
        combustivel.isAcceptableOrUnknown(
          data['combustivel']!,
          _combustivelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_combustivelMeta);
    }
    if (data.containsKey('quantidade_milesimos')) {
      context.handle(
        _quantidadeMilesimosMeta,
        quantidadeMilesimos.isAcceptableOrUnknown(
          data['quantidade_milesimos']!,
          _quantidadeMilesimosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_quantidadeMilesimosMeta);
    }
    if (data.containsKey('preco_milesimos')) {
      context.handle(
        _precoMilesimosMeta,
        precoMilesimos.isAcceptableOrUnknown(
          data['preco_milesimos']!,
          _precoMilesimosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_precoMilesimosMeta);
    }
    if (data.containsKey('total_centavos')) {
      context.handle(
        _totalCentavosMeta,
        totalCentavos.isAcceptableOrUnknown(
          data['total_centavos']!,
          _totalCentavosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalCentavosMeta);
    }
    if (data.containsKey('tanque_cheio')) {
      context.handle(
        _tanqueCheioMeta,
        tanqueCheio.isAcceptableOrUnknown(
          data['tanque_cheio']!,
          _tanqueCheioMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_tanqueCheioMeta);
    }
    if (data.containsKey('esqueceu_anterior')) {
      context.handle(
        _esqueceuAnteriorMeta,
        esqueceuAnterior.isAcceptableOrUnknown(
          data['esqueceu_anterior']!,
          _esqueceuAnteriorMeta,
        ),
      );
    }
    if (data.containsKey('posto_id')) {
      context.handle(
        _postoIdMeta,
        postoId.isAcceptableOrUnknown(data['posto_id']!, _postoIdMeta),
      );
    }
    if (data.containsKey('observacao')) {
      context.handle(
        _observacaoMeta,
        observacao.isAcceptableOrUnknown(data['observacao']!, _observacaoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AbastecimentoLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AbastecimentoLinha(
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
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      atualizadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}atualizado_em'],
      )!,
      excluidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}excluido_em'],
      ),
      veiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}veiculo_id'],
      )!,
      dataHora: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data_hora'],
      )!,
      combustivel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}combustivel'],
      )!,
      quantidadeMilesimos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantidade_milesimos'],
      )!,
      precoMilesimos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}preco_milesimos'],
      )!,
      totalCentavos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_centavos'],
      )!,
      tanqueCheio: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}tanque_cheio'],
      )!,
      esqueceuAnterior: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}esqueceu_anterior'],
      )!,
      postoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}posto_id'],
      ),
      observacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao'],
      ),
    );
  }

  @override
  $AbastecimentosTable createAlias(String alias) {
    return $AbastecimentosTable(attachedDatabase, alias);
  }
}

class AbastecimentoLinha extends DataClass
    implements Insertable<AbastecimentoLinha> {
  final String id;
  final String? issuer;
  final String? subject;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final DateTime? excluidoEm;
  final String veiculoId;
  final DateTime dataHora;
  final String combustivel;
  final int quantidadeMilesimos;
  final int precoMilesimos;
  final int totalCentavos;
  final bool tanqueCheio;

  /// Marcado quando a pessoa esqueceu de registrar o abastecimento anterior:
  /// o intervalo até este lançamento não entra no consumo (schema 5).
  final bool esqueceuAnterior;
  final String? postoId;
  final String? observacao;
  const AbastecimentoLinha({
    required this.id,
    this.issuer,
    this.subject,
    required this.criadoEm,
    required this.atualizadoEm,
    this.excluidoEm,
    required this.veiculoId,
    required this.dataHora,
    required this.combustivel,
    required this.quantidadeMilesimos,
    required this.precoMilesimos,
    required this.totalCentavos,
    required this.tanqueCheio,
    required this.esqueceuAnterior,
    this.postoId,
    this.observacao,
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
    map['criado_em'] = Variable<DateTime>(criadoEm);
    map['atualizado_em'] = Variable<DateTime>(atualizadoEm);
    if (!nullToAbsent || excluidoEm != null) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm);
    }
    map['veiculo_id'] = Variable<String>(veiculoId);
    map['data_hora'] = Variable<DateTime>(dataHora);
    map['combustivel'] = Variable<String>(combustivel);
    map['quantidade_milesimos'] = Variable<int>(quantidadeMilesimos);
    map['preco_milesimos'] = Variable<int>(precoMilesimos);
    map['total_centavos'] = Variable<int>(totalCentavos);
    map['tanque_cheio'] = Variable<bool>(tanqueCheio);
    map['esqueceu_anterior'] = Variable<bool>(esqueceuAnterior);
    if (!nullToAbsent || postoId != null) {
      map['posto_id'] = Variable<String>(postoId);
    }
    if (!nullToAbsent || observacao != null) {
      map['observacao'] = Variable<String>(observacao);
    }
    return map;
  }

  AbastecimentosCompanion toCompanion(bool nullToAbsent) {
    return AbastecimentosCompanion(
      id: Value(id),
      issuer: issuer == null && nullToAbsent
          ? const Value.absent()
          : Value(issuer),
      subject: subject == null && nullToAbsent
          ? const Value.absent()
          : Value(subject),
      criadoEm: Value(criadoEm),
      atualizadoEm: Value(atualizadoEm),
      excluidoEm: excluidoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(excluidoEm),
      veiculoId: Value(veiculoId),
      dataHora: Value(dataHora),
      combustivel: Value(combustivel),
      quantidadeMilesimos: Value(quantidadeMilesimos),
      precoMilesimos: Value(precoMilesimos),
      totalCentavos: Value(totalCentavos),
      tanqueCheio: Value(tanqueCheio),
      esqueceuAnterior: Value(esqueceuAnterior),
      postoId: postoId == null && nullToAbsent
          ? const Value.absent()
          : Value(postoId),
      observacao: observacao == null && nullToAbsent
          ? const Value.absent()
          : Value(observacao),
    );
  }

  factory AbastecimentoLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AbastecimentoLinha(
      id: serializer.fromJson<String>(json['id']),
      issuer: serializer.fromJson<String?>(json['issuer']),
      subject: serializer.fromJson<String?>(json['subject']),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      atualizadoEm: serializer.fromJson<DateTime>(json['atualizadoEm']),
      excluidoEm: serializer.fromJson<DateTime?>(json['excluidoEm']),
      veiculoId: serializer.fromJson<String>(json['veiculoId']),
      dataHora: serializer.fromJson<DateTime>(json['dataHora']),
      combustivel: serializer.fromJson<String>(json['combustivel']),
      quantidadeMilesimos: serializer.fromJson<int>(
        json['quantidadeMilesimos'],
      ),
      precoMilesimos: serializer.fromJson<int>(json['precoMilesimos']),
      totalCentavos: serializer.fromJson<int>(json['totalCentavos']),
      tanqueCheio: serializer.fromJson<bool>(json['tanqueCheio']),
      esqueceuAnterior: serializer.fromJson<bool>(json['esqueceuAnterior']),
      postoId: serializer.fromJson<String?>(json['postoId']),
      observacao: serializer.fromJson<String?>(json['observacao']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'issuer': serializer.toJson<String?>(issuer),
      'subject': serializer.toJson<String?>(subject),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'atualizadoEm': serializer.toJson<DateTime>(atualizadoEm),
      'excluidoEm': serializer.toJson<DateTime?>(excluidoEm),
      'veiculoId': serializer.toJson<String>(veiculoId),
      'dataHora': serializer.toJson<DateTime>(dataHora),
      'combustivel': serializer.toJson<String>(combustivel),
      'quantidadeMilesimos': serializer.toJson<int>(quantidadeMilesimos),
      'precoMilesimos': serializer.toJson<int>(precoMilesimos),
      'totalCentavos': serializer.toJson<int>(totalCentavos),
      'tanqueCheio': serializer.toJson<bool>(tanqueCheio),
      'esqueceuAnterior': serializer.toJson<bool>(esqueceuAnterior),
      'postoId': serializer.toJson<String?>(postoId),
      'observacao': serializer.toJson<String?>(observacao),
    };
  }

  AbastecimentoLinha copyWith({
    String? id,
    Value<String?> issuer = const Value.absent(),
    Value<String?> subject = const Value.absent(),
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    Value<DateTime?> excluidoEm = const Value.absent(),
    String? veiculoId,
    DateTime? dataHora,
    String? combustivel,
    int? quantidadeMilesimos,
    int? precoMilesimos,
    int? totalCentavos,
    bool? tanqueCheio,
    bool? esqueceuAnterior,
    Value<String?> postoId = const Value.absent(),
    Value<String?> observacao = const Value.absent(),
  }) => AbastecimentoLinha(
    id: id ?? this.id,
    issuer: issuer.present ? issuer.value : this.issuer,
    subject: subject.present ? subject.value : this.subject,
    criadoEm: criadoEm ?? this.criadoEm,
    atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    excluidoEm: excluidoEm.present ? excluidoEm.value : this.excluidoEm,
    veiculoId: veiculoId ?? this.veiculoId,
    dataHora: dataHora ?? this.dataHora,
    combustivel: combustivel ?? this.combustivel,
    quantidadeMilesimos: quantidadeMilesimos ?? this.quantidadeMilesimos,
    precoMilesimos: precoMilesimos ?? this.precoMilesimos,
    totalCentavos: totalCentavos ?? this.totalCentavos,
    tanqueCheio: tanqueCheio ?? this.tanqueCheio,
    esqueceuAnterior: esqueceuAnterior ?? this.esqueceuAnterior,
    postoId: postoId.present ? postoId.value : this.postoId,
    observacao: observacao.present ? observacao.value : this.observacao,
  );
  AbastecimentoLinha copyWithCompanion(AbastecimentosCompanion data) {
    return AbastecimentoLinha(
      id: data.id.present ? data.id.value : this.id,
      issuer: data.issuer.present ? data.issuer.value : this.issuer,
      subject: data.subject.present ? data.subject.value : this.subject,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      atualizadoEm: data.atualizadoEm.present
          ? data.atualizadoEm.value
          : this.atualizadoEm,
      excluidoEm: data.excluidoEm.present
          ? data.excluidoEm.value
          : this.excluidoEm,
      veiculoId: data.veiculoId.present ? data.veiculoId.value : this.veiculoId,
      dataHora: data.dataHora.present ? data.dataHora.value : this.dataHora,
      combustivel: data.combustivel.present
          ? data.combustivel.value
          : this.combustivel,
      quantidadeMilesimos: data.quantidadeMilesimos.present
          ? data.quantidadeMilesimos.value
          : this.quantidadeMilesimos,
      precoMilesimos: data.precoMilesimos.present
          ? data.precoMilesimos.value
          : this.precoMilesimos,
      totalCentavos: data.totalCentavos.present
          ? data.totalCentavos.value
          : this.totalCentavos,
      tanqueCheio: data.tanqueCheio.present
          ? data.tanqueCheio.value
          : this.tanqueCheio,
      esqueceuAnterior: data.esqueceuAnterior.present
          ? data.esqueceuAnterior.value
          : this.esqueceuAnterior,
      postoId: data.postoId.present ? data.postoId.value : this.postoId,
      observacao: data.observacao.present
          ? data.observacao.value
          : this.observacao,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AbastecimentoLinha(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('dataHora: $dataHora, ')
          ..write('combustivel: $combustivel, ')
          ..write('quantidadeMilesimos: $quantidadeMilesimos, ')
          ..write('precoMilesimos: $precoMilesimos, ')
          ..write('totalCentavos: $totalCentavos, ')
          ..write('tanqueCheio: $tanqueCheio, ')
          ..write('esqueceuAnterior: $esqueceuAnterior, ')
          ..write('postoId: $postoId, ')
          ..write('observacao: $observacao')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    dataHora,
    combustivel,
    quantidadeMilesimos,
    precoMilesimos,
    totalCentavos,
    tanqueCheio,
    esqueceuAnterior,
    postoId,
    observacao,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AbastecimentoLinha &&
          other.id == this.id &&
          other.issuer == this.issuer &&
          other.subject == this.subject &&
          other.criadoEm == this.criadoEm &&
          other.atualizadoEm == this.atualizadoEm &&
          other.excluidoEm == this.excluidoEm &&
          other.veiculoId == this.veiculoId &&
          other.dataHora == this.dataHora &&
          other.combustivel == this.combustivel &&
          other.quantidadeMilesimos == this.quantidadeMilesimos &&
          other.precoMilesimos == this.precoMilesimos &&
          other.totalCentavos == this.totalCentavos &&
          other.tanqueCheio == this.tanqueCheio &&
          other.esqueceuAnterior == this.esqueceuAnterior &&
          other.postoId == this.postoId &&
          other.observacao == this.observacao);
}

class AbastecimentosCompanion extends UpdateCompanion<AbastecimentoLinha> {
  final Value<String> id;
  final Value<String?> issuer;
  final Value<String?> subject;
  final Value<DateTime> criadoEm;
  final Value<DateTime> atualizadoEm;
  final Value<DateTime?> excluidoEm;
  final Value<String> veiculoId;
  final Value<DateTime> dataHora;
  final Value<String> combustivel;
  final Value<int> quantidadeMilesimos;
  final Value<int> precoMilesimos;
  final Value<int> totalCentavos;
  final Value<bool> tanqueCheio;
  final Value<bool> esqueceuAnterior;
  final Value<String?> postoId;
  final Value<String?> observacao;
  final Value<int> rowid;
  const AbastecimentosCompanion({
    this.id = const Value.absent(),
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    this.veiculoId = const Value.absent(),
    this.dataHora = const Value.absent(),
    this.combustivel = const Value.absent(),
    this.quantidadeMilesimos = const Value.absent(),
    this.precoMilesimos = const Value.absent(),
    this.totalCentavos = const Value.absent(),
    this.tanqueCheio = const Value.absent(),
    this.esqueceuAnterior = const Value.absent(),
    this.postoId = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AbastecimentosCompanion.insert({
    required String id,
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    required String veiculoId,
    required DateTime dataHora,
    required String combustivel,
    required int quantidadeMilesimos,
    required int precoMilesimos,
    required int totalCentavos,
    required bool tanqueCheio,
    this.esqueceuAnterior = const Value.absent(),
    this.postoId = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       veiculoId = Value(veiculoId),
       dataHora = Value(dataHora),
       combustivel = Value(combustivel),
       quantidadeMilesimos = Value(quantidadeMilesimos),
       precoMilesimos = Value(precoMilesimos),
       totalCentavos = Value(totalCentavos),
       tanqueCheio = Value(tanqueCheio);
  static Insertable<AbastecimentoLinha> custom({
    Expression<String>? id,
    Expression<String>? issuer,
    Expression<String>? subject,
    Expression<DateTime>? criadoEm,
    Expression<DateTime>? atualizadoEm,
    Expression<DateTime>? excluidoEm,
    Expression<String>? veiculoId,
    Expression<DateTime>? dataHora,
    Expression<String>? combustivel,
    Expression<int>? quantidadeMilesimos,
    Expression<int>? precoMilesimos,
    Expression<int>? totalCentavos,
    Expression<bool>? tanqueCheio,
    Expression<bool>? esqueceuAnterior,
    Expression<String>? postoId,
    Expression<String>? observacao,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (issuer != null) 'issuer': issuer,
      if (subject != null) 'subject': subject,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (atualizadoEm != null) 'atualizado_em': atualizadoEm,
      if (excluidoEm != null) 'excluido_em': excluidoEm,
      if (veiculoId != null) 'veiculo_id': veiculoId,
      if (dataHora != null) 'data_hora': dataHora,
      if (combustivel != null) 'combustivel': combustivel,
      if (quantidadeMilesimos != null)
        'quantidade_milesimos': quantidadeMilesimos,
      if (precoMilesimos != null) 'preco_milesimos': precoMilesimos,
      if (totalCentavos != null) 'total_centavos': totalCentavos,
      if (tanqueCheio != null) 'tanque_cheio': tanqueCheio,
      if (esqueceuAnterior != null) 'esqueceu_anterior': esqueceuAnterior,
      if (postoId != null) 'posto_id': postoId,
      if (observacao != null) 'observacao': observacao,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AbastecimentosCompanion copyWith({
    Value<String>? id,
    Value<String?>? issuer,
    Value<String?>? subject,
    Value<DateTime>? criadoEm,
    Value<DateTime>? atualizadoEm,
    Value<DateTime?>? excluidoEm,
    Value<String>? veiculoId,
    Value<DateTime>? dataHora,
    Value<String>? combustivel,
    Value<int>? quantidadeMilesimos,
    Value<int>? precoMilesimos,
    Value<int>? totalCentavos,
    Value<bool>? tanqueCheio,
    Value<bool>? esqueceuAnterior,
    Value<String?>? postoId,
    Value<String?>? observacao,
    Value<int>? rowid,
  }) {
    return AbastecimentosCompanion(
      id: id ?? this.id,
      issuer: issuer ?? this.issuer,
      subject: subject ?? this.subject,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      excluidoEm: excluidoEm ?? this.excluidoEm,
      veiculoId: veiculoId ?? this.veiculoId,
      dataHora: dataHora ?? this.dataHora,
      combustivel: combustivel ?? this.combustivel,
      quantidadeMilesimos: quantidadeMilesimos ?? this.quantidadeMilesimos,
      precoMilesimos: precoMilesimos ?? this.precoMilesimos,
      totalCentavos: totalCentavos ?? this.totalCentavos,
      tanqueCheio: tanqueCheio ?? this.tanqueCheio,
      esqueceuAnterior: esqueceuAnterior ?? this.esqueceuAnterior,
      postoId: postoId ?? this.postoId,
      observacao: observacao ?? this.observacao,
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
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (atualizadoEm.present) {
      map['atualizado_em'] = Variable<DateTime>(atualizadoEm.value);
    }
    if (excluidoEm.present) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm.value);
    }
    if (veiculoId.present) {
      map['veiculo_id'] = Variable<String>(veiculoId.value);
    }
    if (dataHora.present) {
      map['data_hora'] = Variable<DateTime>(dataHora.value);
    }
    if (combustivel.present) {
      map['combustivel'] = Variable<String>(combustivel.value);
    }
    if (quantidadeMilesimos.present) {
      map['quantidade_milesimos'] = Variable<int>(quantidadeMilesimos.value);
    }
    if (precoMilesimos.present) {
      map['preco_milesimos'] = Variable<int>(precoMilesimos.value);
    }
    if (totalCentavos.present) {
      map['total_centavos'] = Variable<int>(totalCentavos.value);
    }
    if (tanqueCheio.present) {
      map['tanque_cheio'] = Variable<bool>(tanqueCheio.value);
    }
    if (esqueceuAnterior.present) {
      map['esqueceu_anterior'] = Variable<bool>(esqueceuAnterior.value);
    }
    if (postoId.present) {
      map['posto_id'] = Variable<String>(postoId.value);
    }
    if (observacao.present) {
      map['observacao'] = Variable<String>(observacao.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AbastecimentosCompanion(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('dataHora: $dataHora, ')
          ..write('combustivel: $combustivel, ')
          ..write('quantidadeMilesimos: $quantidadeMilesimos, ')
          ..write('precoMilesimos: $precoMilesimos, ')
          ..write('totalCentavos: $totalCentavos, ')
          ..write('tanqueCheio: $tanqueCheio, ')
          ..write('esqueceuAnterior: $esqueceuAnterior, ')
          ..write('postoId: $postoId, ')
          ..write('observacao: $observacao, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PostosTable extends Postos with TableInfo<$PostosTable, PostoLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PostosTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _excluidoEmMeta = const VerificationMeta(
    'excluidoEm',
  );
  @override
  late final GeneratedColumn<DateTime> excluidoEm = GeneratedColumn<DateTime>(
    'excluido_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nomeMeta = const VerificationMeta('nome');
  @override
  late final GeneratedColumn<String> nome = GeneratedColumn<String>(
    'nome',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bandeiraMeta = const VerificationMeta(
    'bandeira',
  );
  @override
  late final GeneratedColumn<String> bandeira = GeneratedColumn<String>(
    'bandeira',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cidadeMeta = const VerificationMeta('cidade');
  @override
  late final GeneratedColumn<String> cidade = GeneratedColumn<String>(
    'cidade',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    nome,
    bandeira,
    cidade,
    ativo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'postos';
  @override
  VerificationContext validateIntegrity(
    Insertable<PostoLinha> instance, {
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
    if (data.containsKey('excluido_em')) {
      context.handle(
        _excluidoEmMeta,
        excluidoEm.isAcceptableOrUnknown(data['excluido_em']!, _excluidoEmMeta),
      );
    }
    if (data.containsKey('nome')) {
      context.handle(
        _nomeMeta,
        nome.isAcceptableOrUnknown(data['nome']!, _nomeMeta),
      );
    } else if (isInserting) {
      context.missing(_nomeMeta);
    }
    if (data.containsKey('bandeira')) {
      context.handle(
        _bandeiraMeta,
        bandeira.isAcceptableOrUnknown(data['bandeira']!, _bandeiraMeta),
      );
    }
    if (data.containsKey('cidade')) {
      context.handle(
        _cidadeMeta,
        cidade.isAcceptableOrUnknown(data['cidade']!, _cidadeMeta),
      );
    }
    if (data.containsKey('ativo')) {
      context.handle(
        _ativoMeta,
        ativo.isAcceptableOrUnknown(data['ativo']!, _ativoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PostoLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PostoLinha(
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
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      atualizadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}atualizado_em'],
      )!,
      excluidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}excluido_em'],
      ),
      nome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome'],
      )!,
      bandeira: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bandeira'],
      ),
      cidade: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cidade'],
      ),
      ativo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ativo'],
      )!,
    );
  }

  @override
  $PostosTable createAlias(String alias) {
    return $PostosTable(attachedDatabase, alias);
  }
}

class PostoLinha extends DataClass implements Insertable<PostoLinha> {
  final String id;
  final String? issuer;
  final String? subject;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final DateTime? excluidoEm;
  final String nome;
  final String? bandeira;
  final String? cidade;
  final bool ativo;
  const PostoLinha({
    required this.id,
    this.issuer,
    this.subject,
    required this.criadoEm,
    required this.atualizadoEm,
    this.excluidoEm,
    required this.nome,
    this.bandeira,
    this.cidade,
    required this.ativo,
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
    map['criado_em'] = Variable<DateTime>(criadoEm);
    map['atualizado_em'] = Variable<DateTime>(atualizadoEm);
    if (!nullToAbsent || excluidoEm != null) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm);
    }
    map['nome'] = Variable<String>(nome);
    if (!nullToAbsent || bandeira != null) {
      map['bandeira'] = Variable<String>(bandeira);
    }
    if (!nullToAbsent || cidade != null) {
      map['cidade'] = Variable<String>(cidade);
    }
    map['ativo'] = Variable<bool>(ativo);
    return map;
  }

  PostosCompanion toCompanion(bool nullToAbsent) {
    return PostosCompanion(
      id: Value(id),
      issuer: issuer == null && nullToAbsent
          ? const Value.absent()
          : Value(issuer),
      subject: subject == null && nullToAbsent
          ? const Value.absent()
          : Value(subject),
      criadoEm: Value(criadoEm),
      atualizadoEm: Value(atualizadoEm),
      excluidoEm: excluidoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(excluidoEm),
      nome: Value(nome),
      bandeira: bandeira == null && nullToAbsent
          ? const Value.absent()
          : Value(bandeira),
      cidade: cidade == null && nullToAbsent
          ? const Value.absent()
          : Value(cidade),
      ativo: Value(ativo),
    );
  }

  factory PostoLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PostoLinha(
      id: serializer.fromJson<String>(json['id']),
      issuer: serializer.fromJson<String?>(json['issuer']),
      subject: serializer.fromJson<String?>(json['subject']),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      atualizadoEm: serializer.fromJson<DateTime>(json['atualizadoEm']),
      excluidoEm: serializer.fromJson<DateTime?>(json['excluidoEm']),
      nome: serializer.fromJson<String>(json['nome']),
      bandeira: serializer.fromJson<String?>(json['bandeira']),
      cidade: serializer.fromJson<String?>(json['cidade']),
      ativo: serializer.fromJson<bool>(json['ativo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'issuer': serializer.toJson<String?>(issuer),
      'subject': serializer.toJson<String?>(subject),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'atualizadoEm': serializer.toJson<DateTime>(atualizadoEm),
      'excluidoEm': serializer.toJson<DateTime?>(excluidoEm),
      'nome': serializer.toJson<String>(nome),
      'bandeira': serializer.toJson<String?>(bandeira),
      'cidade': serializer.toJson<String?>(cidade),
      'ativo': serializer.toJson<bool>(ativo),
    };
  }

  PostoLinha copyWith({
    String? id,
    Value<String?> issuer = const Value.absent(),
    Value<String?> subject = const Value.absent(),
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    Value<DateTime?> excluidoEm = const Value.absent(),
    String? nome,
    Value<String?> bandeira = const Value.absent(),
    Value<String?> cidade = const Value.absent(),
    bool? ativo,
  }) => PostoLinha(
    id: id ?? this.id,
    issuer: issuer.present ? issuer.value : this.issuer,
    subject: subject.present ? subject.value : this.subject,
    criadoEm: criadoEm ?? this.criadoEm,
    atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    excluidoEm: excluidoEm.present ? excluidoEm.value : this.excluidoEm,
    nome: nome ?? this.nome,
    bandeira: bandeira.present ? bandeira.value : this.bandeira,
    cidade: cidade.present ? cidade.value : this.cidade,
    ativo: ativo ?? this.ativo,
  );
  PostoLinha copyWithCompanion(PostosCompanion data) {
    return PostoLinha(
      id: data.id.present ? data.id.value : this.id,
      issuer: data.issuer.present ? data.issuer.value : this.issuer,
      subject: data.subject.present ? data.subject.value : this.subject,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      atualizadoEm: data.atualizadoEm.present
          ? data.atualizadoEm.value
          : this.atualizadoEm,
      excluidoEm: data.excluidoEm.present
          ? data.excluidoEm.value
          : this.excluidoEm,
      nome: data.nome.present ? data.nome.value : this.nome,
      bandeira: data.bandeira.present ? data.bandeira.value : this.bandeira,
      cidade: data.cidade.present ? data.cidade.value : this.cidade,
      ativo: data.ativo.present ? data.ativo.value : this.ativo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PostoLinha(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('nome: $nome, ')
          ..write('bandeira: $bandeira, ')
          ..write('cidade: $cidade, ')
          ..write('ativo: $ativo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    nome,
    bandeira,
    cidade,
    ativo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PostoLinha &&
          other.id == this.id &&
          other.issuer == this.issuer &&
          other.subject == this.subject &&
          other.criadoEm == this.criadoEm &&
          other.atualizadoEm == this.atualizadoEm &&
          other.excluidoEm == this.excluidoEm &&
          other.nome == this.nome &&
          other.bandeira == this.bandeira &&
          other.cidade == this.cidade &&
          other.ativo == this.ativo);
}

class PostosCompanion extends UpdateCompanion<PostoLinha> {
  final Value<String> id;
  final Value<String?> issuer;
  final Value<String?> subject;
  final Value<DateTime> criadoEm;
  final Value<DateTime> atualizadoEm;
  final Value<DateTime?> excluidoEm;
  final Value<String> nome;
  final Value<String?> bandeira;
  final Value<String?> cidade;
  final Value<bool> ativo;
  final Value<int> rowid;
  const PostosCompanion({
    this.id = const Value.absent(),
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    this.nome = const Value.absent(),
    this.bandeira = const Value.absent(),
    this.cidade = const Value.absent(),
    this.ativo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PostosCompanion.insert({
    required String id,
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    required String nome,
    this.bandeira = const Value.absent(),
    this.cidade = const Value.absent(),
    this.ativo = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nome = Value(nome);
  static Insertable<PostoLinha> custom({
    Expression<String>? id,
    Expression<String>? issuer,
    Expression<String>? subject,
    Expression<DateTime>? criadoEm,
    Expression<DateTime>? atualizadoEm,
    Expression<DateTime>? excluidoEm,
    Expression<String>? nome,
    Expression<String>? bandeira,
    Expression<String>? cidade,
    Expression<bool>? ativo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (issuer != null) 'issuer': issuer,
      if (subject != null) 'subject': subject,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (atualizadoEm != null) 'atualizado_em': atualizadoEm,
      if (excluidoEm != null) 'excluido_em': excluidoEm,
      if (nome != null) 'nome': nome,
      if (bandeira != null) 'bandeira': bandeira,
      if (cidade != null) 'cidade': cidade,
      if (ativo != null) 'ativo': ativo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PostosCompanion copyWith({
    Value<String>? id,
    Value<String?>? issuer,
    Value<String?>? subject,
    Value<DateTime>? criadoEm,
    Value<DateTime>? atualizadoEm,
    Value<DateTime?>? excluidoEm,
    Value<String>? nome,
    Value<String?>? bandeira,
    Value<String?>? cidade,
    Value<bool>? ativo,
    Value<int>? rowid,
  }) {
    return PostosCompanion(
      id: id ?? this.id,
      issuer: issuer ?? this.issuer,
      subject: subject ?? this.subject,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      excluidoEm: excluidoEm ?? this.excluidoEm,
      nome: nome ?? this.nome,
      bandeira: bandeira ?? this.bandeira,
      cidade: cidade ?? this.cidade,
      ativo: ativo ?? this.ativo,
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
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (atualizadoEm.present) {
      map['atualizado_em'] = Variable<DateTime>(atualizadoEm.value);
    }
    if (excluidoEm.present) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm.value);
    }
    if (nome.present) {
      map['nome'] = Variable<String>(nome.value);
    }
    if (bandeira.present) {
      map['bandeira'] = Variable<String>(bandeira.value);
    }
    if (cidade.present) {
      map['cidade'] = Variable<String>(cidade.value);
    }
    if (ativo.present) {
      map['ativo'] = Variable<bool>(ativo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PostosCompanion(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('nome: $nome, ')
          ..write('bandeira: $bandeira, ')
          ..write('cidade: $cidade, ')
          ..write('ativo: $ativo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ManutencoesTable extends Manutencoes
    with TableInfo<$ManutencoesTable, ManutencaoLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ManutencoesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _excluidoEmMeta = const VerificationMeta(
    'excluidoEm',
  );
  @override
  late final GeneratedColumn<DateTime> excluidoEm = GeneratedColumn<DateTime>(
    'excluido_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _veiculoIdMeta = const VerificationMeta(
    'veiculoId',
  );
  @override
  late final GeneratedColumn<String> veiculoId = GeneratedColumn<String>(
    'veiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataHoraMeta = const VerificationMeta(
    'dataHora',
  );
  @override
  late final GeneratedColumn<DateTime> dataHora = GeneratedColumn<DateTime>(
    'data_hora',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  @override
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoriaMeta = const VerificationMeta(
    'categoria',
  );
  @override
  late final GeneratedColumn<String> categoria = GeneratedColumn<String>(
    'categoria',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descricaoMeta = const VerificationMeta(
    'descricao',
  );
  @override
  late final GeneratedColumn<String> descricao = GeneratedColumn<String>(
    'descricao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pecasCentavosMeta = const VerificationMeta(
    'pecasCentavos',
  );
  @override
  late final GeneratedColumn<int> pecasCentavos = GeneratedColumn<int>(
    'pecas_centavos',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maoDeObraCentavosMeta = const VerificationMeta(
    'maoDeObraCentavos',
  );
  @override
  late final GeneratedColumn<int> maoDeObraCentavos = GeneratedColumn<int>(
    'mao_de_obra_centavos',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalCentavosMeta = const VerificationMeta(
    'totalCentavos',
  );
  @override
  late final GeneratedColumn<int> totalCentavos = GeneratedColumn<int>(
    'total_centavos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _oficinaMeta = const VerificationMeta(
    'oficina',
  );
  @override
  late final GeneratedColumn<String> oficina = GeneratedColumn<String>(
    'oficina',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _observacaoMeta = const VerificationMeta(
    'observacao',
  );
  @override
  late final GeneratedColumn<String> observacao = GeneratedColumn<String>(
    'observacao',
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
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    dataHora,
    tipo,
    categoria,
    descricao,
    pecasCentavos,
    maoDeObraCentavos,
    totalCentavos,
    oficina,
    observacao,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'manutencoes';
  @override
  VerificationContext validateIntegrity(
    Insertable<ManutencaoLinha> instance, {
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
    if (data.containsKey('excluido_em')) {
      context.handle(
        _excluidoEmMeta,
        excluidoEm.isAcceptableOrUnknown(data['excluido_em']!, _excluidoEmMeta),
      );
    }
    if (data.containsKey('veiculo_id')) {
      context.handle(
        _veiculoIdMeta,
        veiculoId.isAcceptableOrUnknown(data['veiculo_id']!, _veiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_veiculoIdMeta);
    }
    if (data.containsKey('data_hora')) {
      context.handle(
        _dataHoraMeta,
        dataHora.isAcceptableOrUnknown(data['data_hora']!, _dataHoraMeta),
      );
    } else if (isInserting) {
      context.missing(_dataHoraMeta);
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoMeta);
    }
    if (data.containsKey('categoria')) {
      context.handle(
        _categoriaMeta,
        categoria.isAcceptableOrUnknown(data['categoria']!, _categoriaMeta),
      );
    } else if (isInserting) {
      context.missing(_categoriaMeta);
    }
    if (data.containsKey('descricao')) {
      context.handle(
        _descricaoMeta,
        descricao.isAcceptableOrUnknown(data['descricao']!, _descricaoMeta),
      );
    }
    if (data.containsKey('pecas_centavos')) {
      context.handle(
        _pecasCentavosMeta,
        pecasCentavos.isAcceptableOrUnknown(
          data['pecas_centavos']!,
          _pecasCentavosMeta,
        ),
      );
    }
    if (data.containsKey('mao_de_obra_centavos')) {
      context.handle(
        _maoDeObraCentavosMeta,
        maoDeObraCentavos.isAcceptableOrUnknown(
          data['mao_de_obra_centavos']!,
          _maoDeObraCentavosMeta,
        ),
      );
    }
    if (data.containsKey('total_centavos')) {
      context.handle(
        _totalCentavosMeta,
        totalCentavos.isAcceptableOrUnknown(
          data['total_centavos']!,
          _totalCentavosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalCentavosMeta);
    }
    if (data.containsKey('oficina')) {
      context.handle(
        _oficinaMeta,
        oficina.isAcceptableOrUnknown(data['oficina']!, _oficinaMeta),
      );
    }
    if (data.containsKey('observacao')) {
      context.handle(
        _observacaoMeta,
        observacao.isAcceptableOrUnknown(data['observacao']!, _observacaoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ManutencaoLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ManutencaoLinha(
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
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      atualizadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}atualizado_em'],
      )!,
      excluidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}excluido_em'],
      ),
      veiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}veiculo_id'],
      )!,
      dataHora: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data_hora'],
      )!,
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      categoria: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoria'],
      )!,
      descricao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descricao'],
      ),
      pecasCentavos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pecas_centavos'],
      ),
      maoDeObraCentavos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mao_de_obra_centavos'],
      ),
      totalCentavos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_centavos'],
      )!,
      oficina: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}oficina'],
      ),
      observacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao'],
      ),
    );
  }

  @override
  $ManutencoesTable createAlias(String alias) {
    return $ManutencoesTable(attachedDatabase, alias);
  }
}

class ManutencaoLinha extends DataClass implements Insertable<ManutencaoLinha> {
  final String id;
  final String? issuer;
  final String? subject;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final DateTime? excluidoEm;
  final String veiculoId;
  final DateTime dataHora;

  /// `preventiva` ou `corretiva`.
  final String tipo;
  final String categoria;
  final String? descricao;
  final int? pecasCentavos;
  final int? maoDeObraCentavos;
  final int totalCentavos;
  final String? oficina;
  final String? observacao;
  const ManutencaoLinha({
    required this.id,
    this.issuer,
    this.subject,
    required this.criadoEm,
    required this.atualizadoEm,
    this.excluidoEm,
    required this.veiculoId,
    required this.dataHora,
    required this.tipo,
    required this.categoria,
    this.descricao,
    this.pecasCentavos,
    this.maoDeObraCentavos,
    required this.totalCentavos,
    this.oficina,
    this.observacao,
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
    map['criado_em'] = Variable<DateTime>(criadoEm);
    map['atualizado_em'] = Variable<DateTime>(atualizadoEm);
    if (!nullToAbsent || excluidoEm != null) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm);
    }
    map['veiculo_id'] = Variable<String>(veiculoId);
    map['data_hora'] = Variable<DateTime>(dataHora);
    map['tipo'] = Variable<String>(tipo);
    map['categoria'] = Variable<String>(categoria);
    if (!nullToAbsent || descricao != null) {
      map['descricao'] = Variable<String>(descricao);
    }
    if (!nullToAbsent || pecasCentavos != null) {
      map['pecas_centavos'] = Variable<int>(pecasCentavos);
    }
    if (!nullToAbsent || maoDeObraCentavos != null) {
      map['mao_de_obra_centavos'] = Variable<int>(maoDeObraCentavos);
    }
    map['total_centavos'] = Variable<int>(totalCentavos);
    if (!nullToAbsent || oficina != null) {
      map['oficina'] = Variable<String>(oficina);
    }
    if (!nullToAbsent || observacao != null) {
      map['observacao'] = Variable<String>(observacao);
    }
    return map;
  }

  ManutencoesCompanion toCompanion(bool nullToAbsent) {
    return ManutencoesCompanion(
      id: Value(id),
      issuer: issuer == null && nullToAbsent
          ? const Value.absent()
          : Value(issuer),
      subject: subject == null && nullToAbsent
          ? const Value.absent()
          : Value(subject),
      criadoEm: Value(criadoEm),
      atualizadoEm: Value(atualizadoEm),
      excluidoEm: excluidoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(excluidoEm),
      veiculoId: Value(veiculoId),
      dataHora: Value(dataHora),
      tipo: Value(tipo),
      categoria: Value(categoria),
      descricao: descricao == null && nullToAbsent
          ? const Value.absent()
          : Value(descricao),
      pecasCentavos: pecasCentavos == null && nullToAbsent
          ? const Value.absent()
          : Value(pecasCentavos),
      maoDeObraCentavos: maoDeObraCentavos == null && nullToAbsent
          ? const Value.absent()
          : Value(maoDeObraCentavos),
      totalCentavos: Value(totalCentavos),
      oficina: oficina == null && nullToAbsent
          ? const Value.absent()
          : Value(oficina),
      observacao: observacao == null && nullToAbsent
          ? const Value.absent()
          : Value(observacao),
    );
  }

  factory ManutencaoLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ManutencaoLinha(
      id: serializer.fromJson<String>(json['id']),
      issuer: serializer.fromJson<String?>(json['issuer']),
      subject: serializer.fromJson<String?>(json['subject']),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      atualizadoEm: serializer.fromJson<DateTime>(json['atualizadoEm']),
      excluidoEm: serializer.fromJson<DateTime?>(json['excluidoEm']),
      veiculoId: serializer.fromJson<String>(json['veiculoId']),
      dataHora: serializer.fromJson<DateTime>(json['dataHora']),
      tipo: serializer.fromJson<String>(json['tipo']),
      categoria: serializer.fromJson<String>(json['categoria']),
      descricao: serializer.fromJson<String?>(json['descricao']),
      pecasCentavos: serializer.fromJson<int?>(json['pecasCentavos']),
      maoDeObraCentavos: serializer.fromJson<int?>(json['maoDeObraCentavos']),
      totalCentavos: serializer.fromJson<int>(json['totalCentavos']),
      oficina: serializer.fromJson<String?>(json['oficina']),
      observacao: serializer.fromJson<String?>(json['observacao']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'issuer': serializer.toJson<String?>(issuer),
      'subject': serializer.toJson<String?>(subject),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'atualizadoEm': serializer.toJson<DateTime>(atualizadoEm),
      'excluidoEm': serializer.toJson<DateTime?>(excluidoEm),
      'veiculoId': serializer.toJson<String>(veiculoId),
      'dataHora': serializer.toJson<DateTime>(dataHora),
      'tipo': serializer.toJson<String>(tipo),
      'categoria': serializer.toJson<String>(categoria),
      'descricao': serializer.toJson<String?>(descricao),
      'pecasCentavos': serializer.toJson<int?>(pecasCentavos),
      'maoDeObraCentavos': serializer.toJson<int?>(maoDeObraCentavos),
      'totalCentavos': serializer.toJson<int>(totalCentavos),
      'oficina': serializer.toJson<String?>(oficina),
      'observacao': serializer.toJson<String?>(observacao),
    };
  }

  ManutencaoLinha copyWith({
    String? id,
    Value<String?> issuer = const Value.absent(),
    Value<String?> subject = const Value.absent(),
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    Value<DateTime?> excluidoEm = const Value.absent(),
    String? veiculoId,
    DateTime? dataHora,
    String? tipo,
    String? categoria,
    Value<String?> descricao = const Value.absent(),
    Value<int?> pecasCentavos = const Value.absent(),
    Value<int?> maoDeObraCentavos = const Value.absent(),
    int? totalCentavos,
    Value<String?> oficina = const Value.absent(),
    Value<String?> observacao = const Value.absent(),
  }) => ManutencaoLinha(
    id: id ?? this.id,
    issuer: issuer.present ? issuer.value : this.issuer,
    subject: subject.present ? subject.value : this.subject,
    criadoEm: criadoEm ?? this.criadoEm,
    atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    excluidoEm: excluidoEm.present ? excluidoEm.value : this.excluidoEm,
    veiculoId: veiculoId ?? this.veiculoId,
    dataHora: dataHora ?? this.dataHora,
    tipo: tipo ?? this.tipo,
    categoria: categoria ?? this.categoria,
    descricao: descricao.present ? descricao.value : this.descricao,
    pecasCentavos: pecasCentavos.present
        ? pecasCentavos.value
        : this.pecasCentavos,
    maoDeObraCentavos: maoDeObraCentavos.present
        ? maoDeObraCentavos.value
        : this.maoDeObraCentavos,
    totalCentavos: totalCentavos ?? this.totalCentavos,
    oficina: oficina.present ? oficina.value : this.oficina,
    observacao: observacao.present ? observacao.value : this.observacao,
  );
  ManutencaoLinha copyWithCompanion(ManutencoesCompanion data) {
    return ManutencaoLinha(
      id: data.id.present ? data.id.value : this.id,
      issuer: data.issuer.present ? data.issuer.value : this.issuer,
      subject: data.subject.present ? data.subject.value : this.subject,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      atualizadoEm: data.atualizadoEm.present
          ? data.atualizadoEm.value
          : this.atualizadoEm,
      excluidoEm: data.excluidoEm.present
          ? data.excluidoEm.value
          : this.excluidoEm,
      veiculoId: data.veiculoId.present ? data.veiculoId.value : this.veiculoId,
      dataHora: data.dataHora.present ? data.dataHora.value : this.dataHora,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      categoria: data.categoria.present ? data.categoria.value : this.categoria,
      descricao: data.descricao.present ? data.descricao.value : this.descricao,
      pecasCentavos: data.pecasCentavos.present
          ? data.pecasCentavos.value
          : this.pecasCentavos,
      maoDeObraCentavos: data.maoDeObraCentavos.present
          ? data.maoDeObraCentavos.value
          : this.maoDeObraCentavos,
      totalCentavos: data.totalCentavos.present
          ? data.totalCentavos.value
          : this.totalCentavos,
      oficina: data.oficina.present ? data.oficina.value : this.oficina,
      observacao: data.observacao.present
          ? data.observacao.value
          : this.observacao,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ManutencaoLinha(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('dataHora: $dataHora, ')
          ..write('tipo: $tipo, ')
          ..write('categoria: $categoria, ')
          ..write('descricao: $descricao, ')
          ..write('pecasCentavos: $pecasCentavos, ')
          ..write('maoDeObraCentavos: $maoDeObraCentavos, ')
          ..write('totalCentavos: $totalCentavos, ')
          ..write('oficina: $oficina, ')
          ..write('observacao: $observacao')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    dataHora,
    tipo,
    categoria,
    descricao,
    pecasCentavos,
    maoDeObraCentavos,
    totalCentavos,
    oficina,
    observacao,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ManutencaoLinha &&
          other.id == this.id &&
          other.issuer == this.issuer &&
          other.subject == this.subject &&
          other.criadoEm == this.criadoEm &&
          other.atualizadoEm == this.atualizadoEm &&
          other.excluidoEm == this.excluidoEm &&
          other.veiculoId == this.veiculoId &&
          other.dataHora == this.dataHora &&
          other.tipo == this.tipo &&
          other.categoria == this.categoria &&
          other.descricao == this.descricao &&
          other.pecasCentavos == this.pecasCentavos &&
          other.maoDeObraCentavos == this.maoDeObraCentavos &&
          other.totalCentavos == this.totalCentavos &&
          other.oficina == this.oficina &&
          other.observacao == this.observacao);
}

class ManutencoesCompanion extends UpdateCompanion<ManutencaoLinha> {
  final Value<String> id;
  final Value<String?> issuer;
  final Value<String?> subject;
  final Value<DateTime> criadoEm;
  final Value<DateTime> atualizadoEm;
  final Value<DateTime?> excluidoEm;
  final Value<String> veiculoId;
  final Value<DateTime> dataHora;
  final Value<String> tipo;
  final Value<String> categoria;
  final Value<String?> descricao;
  final Value<int?> pecasCentavos;
  final Value<int?> maoDeObraCentavos;
  final Value<int> totalCentavos;
  final Value<String?> oficina;
  final Value<String?> observacao;
  final Value<int> rowid;
  const ManutencoesCompanion({
    this.id = const Value.absent(),
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    this.veiculoId = const Value.absent(),
    this.dataHora = const Value.absent(),
    this.tipo = const Value.absent(),
    this.categoria = const Value.absent(),
    this.descricao = const Value.absent(),
    this.pecasCentavos = const Value.absent(),
    this.maoDeObraCentavos = const Value.absent(),
    this.totalCentavos = const Value.absent(),
    this.oficina = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ManutencoesCompanion.insert({
    required String id,
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    required String veiculoId,
    required DateTime dataHora,
    required String tipo,
    required String categoria,
    this.descricao = const Value.absent(),
    this.pecasCentavos = const Value.absent(),
    this.maoDeObraCentavos = const Value.absent(),
    required int totalCentavos,
    this.oficina = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       veiculoId = Value(veiculoId),
       dataHora = Value(dataHora),
       tipo = Value(tipo),
       categoria = Value(categoria),
       totalCentavos = Value(totalCentavos);
  static Insertable<ManutencaoLinha> custom({
    Expression<String>? id,
    Expression<String>? issuer,
    Expression<String>? subject,
    Expression<DateTime>? criadoEm,
    Expression<DateTime>? atualizadoEm,
    Expression<DateTime>? excluidoEm,
    Expression<String>? veiculoId,
    Expression<DateTime>? dataHora,
    Expression<String>? tipo,
    Expression<String>? categoria,
    Expression<String>? descricao,
    Expression<int>? pecasCentavos,
    Expression<int>? maoDeObraCentavos,
    Expression<int>? totalCentavos,
    Expression<String>? oficina,
    Expression<String>? observacao,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (issuer != null) 'issuer': issuer,
      if (subject != null) 'subject': subject,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (atualizadoEm != null) 'atualizado_em': atualizadoEm,
      if (excluidoEm != null) 'excluido_em': excluidoEm,
      if (veiculoId != null) 'veiculo_id': veiculoId,
      if (dataHora != null) 'data_hora': dataHora,
      if (tipo != null) 'tipo': tipo,
      if (categoria != null) 'categoria': categoria,
      if (descricao != null) 'descricao': descricao,
      if (pecasCentavos != null) 'pecas_centavos': pecasCentavos,
      if (maoDeObraCentavos != null) 'mao_de_obra_centavos': maoDeObraCentavos,
      if (totalCentavos != null) 'total_centavos': totalCentavos,
      if (oficina != null) 'oficina': oficina,
      if (observacao != null) 'observacao': observacao,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ManutencoesCompanion copyWith({
    Value<String>? id,
    Value<String?>? issuer,
    Value<String?>? subject,
    Value<DateTime>? criadoEm,
    Value<DateTime>? atualizadoEm,
    Value<DateTime?>? excluidoEm,
    Value<String>? veiculoId,
    Value<DateTime>? dataHora,
    Value<String>? tipo,
    Value<String>? categoria,
    Value<String?>? descricao,
    Value<int?>? pecasCentavos,
    Value<int?>? maoDeObraCentavos,
    Value<int>? totalCentavos,
    Value<String?>? oficina,
    Value<String?>? observacao,
    Value<int>? rowid,
  }) {
    return ManutencoesCompanion(
      id: id ?? this.id,
      issuer: issuer ?? this.issuer,
      subject: subject ?? this.subject,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      excluidoEm: excluidoEm ?? this.excluidoEm,
      veiculoId: veiculoId ?? this.veiculoId,
      dataHora: dataHora ?? this.dataHora,
      tipo: tipo ?? this.tipo,
      categoria: categoria ?? this.categoria,
      descricao: descricao ?? this.descricao,
      pecasCentavos: pecasCentavos ?? this.pecasCentavos,
      maoDeObraCentavos: maoDeObraCentavos ?? this.maoDeObraCentavos,
      totalCentavos: totalCentavos ?? this.totalCentavos,
      oficina: oficina ?? this.oficina,
      observacao: observacao ?? this.observacao,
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
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (atualizadoEm.present) {
      map['atualizado_em'] = Variable<DateTime>(atualizadoEm.value);
    }
    if (excluidoEm.present) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm.value);
    }
    if (veiculoId.present) {
      map['veiculo_id'] = Variable<String>(veiculoId.value);
    }
    if (dataHora.present) {
      map['data_hora'] = Variable<DateTime>(dataHora.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (categoria.present) {
      map['categoria'] = Variable<String>(categoria.value);
    }
    if (descricao.present) {
      map['descricao'] = Variable<String>(descricao.value);
    }
    if (pecasCentavos.present) {
      map['pecas_centavos'] = Variable<int>(pecasCentavos.value);
    }
    if (maoDeObraCentavos.present) {
      map['mao_de_obra_centavos'] = Variable<int>(maoDeObraCentavos.value);
    }
    if (totalCentavos.present) {
      map['total_centavos'] = Variable<int>(totalCentavos.value);
    }
    if (oficina.present) {
      map['oficina'] = Variable<String>(oficina.value);
    }
    if (observacao.present) {
      map['observacao'] = Variable<String>(observacao.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ManutencoesCompanion(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('dataHora: $dataHora, ')
          ..write('tipo: $tipo, ')
          ..write('categoria: $categoria, ')
          ..write('descricao: $descricao, ')
          ..write('pecasCentavos: $pecasCentavos, ')
          ..write('maoDeObraCentavos: $maoDeObraCentavos, ')
          ..write('totalCentavos: $totalCentavos, ')
          ..write('oficina: $oficina, ')
          ..write('observacao: $observacao, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LembretesTable extends Lembretes
    with TableInfo<$LembretesTable, LembreteLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LembretesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _excluidoEmMeta = const VerificationMeta(
    'excluidoEm',
  );
  @override
  late final GeneratedColumn<DateTime> excluidoEm = GeneratedColumn<DateTime>(
    'excluido_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _veiculoIdMeta = const VerificationMeta(
    'veiculoId',
  );
  @override
  late final GeneratedColumn<String> veiculoId = GeneratedColumn<String>(
    'veiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tituloMeta = const VerificationMeta('titulo');
  @override
  late final GeneratedColumn<String> titulo = GeneratedColumn<String>(
    'titulo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _observacaoMeta = const VerificationMeta(
    'observacao',
  );
  @override
  late final GeneratedColumn<String> observacao = GeneratedColumn<String>(
    'observacao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dataAlvoMeta = const VerificationMeta(
    'dataAlvo',
  );
  @override
  late final GeneratedColumn<DateTime> dataAlvo = GeneratedColumn<DateTime>(
    'data_alvo',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _horaNotificacaoMinutosMeta =
      const VerificationMeta('horaNotificacaoMinutos');
  @override
  late final GeneratedColumn<int> horaNotificacaoMinutos = GeneratedColumn<int>(
    'hora_notificacao_minutos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(480),
  );
  static const VerificationMeta _odometroAlvoKmMeta = const VerificationMeta(
    'odometroAlvoKm',
  );
  @override
  late final GeneratedColumn<int> odometroAlvoKm = GeneratedColumn<int>(
    'odometro_alvo_km',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _antecedenciaDiasMeta = const VerificationMeta(
    'antecedenciaDias',
  );
  @override
  late final GeneratedColumn<int> antecedenciaDias = GeneratedColumn<int>(
    'antecedencia_dias',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _antecedenciaKmMeta = const VerificationMeta(
    'antecedenciaKm',
  );
  @override
  late final GeneratedColumn<int> antecedenciaKm = GeneratedColumn<int>(
    'antecedencia_km',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recorrenciaDiasMeta = const VerificationMeta(
    'recorrenciaDias',
  );
  @override
  late final GeneratedColumn<int> recorrenciaDias = GeneratedColumn<int>(
    'recorrencia_dias',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recorrenciaMesesMeta = const VerificationMeta(
    'recorrenciaMeses',
  );
  @override
  late final GeneratedColumn<int> recorrenciaMeses = GeneratedColumn<int>(
    'recorrencia_meses',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recorrenciaKmMeta = const VerificationMeta(
    'recorrenciaKm',
  );
  @override
  late final GeneratedColumn<int> recorrenciaKm = GeneratedColumn<int>(
    'recorrencia_km',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoriaManutencaoMeta =
      const VerificationMeta('categoriaManutencao');
  @override
  late final GeneratedColumn<String> categoriaManutencao =
      GeneratedColumn<String>(
        'categoria_manutencao',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _manutencaoOrigemIdMeta =
      const VerificationMeta('manutencaoOrigemId');
  @override
  late final GeneratedColumn<String> manutencaoOrigemId =
      GeneratedColumn<String>(
        'manutencao_origem_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _manutencaoConclusaoIdMeta =
      const VerificationMeta('manutencaoConclusaoId');
  @override
  late final GeneratedColumn<String> manutencaoConclusaoId =
      GeneratedColumn<String>(
        'manutencao_conclusao_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lembreteOrigemIdMeta = const VerificationMeta(
    'lembreteOrigemId',
  );
  @override
  late final GeneratedColumn<String> lembreteOrigemId = GeneratedColumn<String>(
    'lembrete_origem_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _concluidoEmMeta = const VerificationMeta(
    'concluidoEm',
  );
  @override
  late final GeneratedColumn<DateTime> concluidoEm = GeneratedColumn<DateTime>(
    'concluido_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _odometroConclusaoKmMeta =
      const VerificationMeta('odometroConclusaoKm');
  @override
  late final GeneratedColumn<int> odometroConclusaoKm = GeneratedColumn<int>(
    'odometro_conclusao_km',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notificadoProximoEmMeta =
      const VerificationMeta('notificadoProximoEm');
  @override
  late final GeneratedColumn<DateTime> notificadoProximoEm =
      GeneratedColumn<DateTime>(
        'notificado_proximo_em',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _notificadoVencidoEmMeta =
      const VerificationMeta('notificadoVencidoEm');
  @override
  late final GeneratedColumn<DateTime> notificadoVencidoEm =
      GeneratedColumn<DateTime>(
        'notificado_vencido_em',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _revisaoCriteriosMeta = const VerificationMeta(
    'revisaoCriterios',
  );
  @override
  late final GeneratedColumn<int> revisaoCriterios = GeneratedColumn<int>(
    'revisao_criterios',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    titulo,
    observacao,
    dataAlvo,
    horaNotificacaoMinutos,
    odometroAlvoKm,
    antecedenciaDias,
    antecedenciaKm,
    recorrenciaDias,
    recorrenciaMeses,
    recorrenciaKm,
    categoriaManutencao,
    manutencaoOrigemId,
    manutencaoConclusaoId,
    lembreteOrigemId,
    concluidoEm,
    odometroConclusaoKm,
    notificadoProximoEm,
    notificadoVencidoEm,
    revisaoCriterios,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lembretes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LembreteLinha> instance, {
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
    if (data.containsKey('excluido_em')) {
      context.handle(
        _excluidoEmMeta,
        excluidoEm.isAcceptableOrUnknown(data['excluido_em']!, _excluidoEmMeta),
      );
    }
    if (data.containsKey('veiculo_id')) {
      context.handle(
        _veiculoIdMeta,
        veiculoId.isAcceptableOrUnknown(data['veiculo_id']!, _veiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_veiculoIdMeta);
    }
    if (data.containsKey('titulo')) {
      context.handle(
        _tituloMeta,
        titulo.isAcceptableOrUnknown(data['titulo']!, _tituloMeta),
      );
    } else if (isInserting) {
      context.missing(_tituloMeta);
    }
    if (data.containsKey('observacao')) {
      context.handle(
        _observacaoMeta,
        observacao.isAcceptableOrUnknown(data['observacao']!, _observacaoMeta),
      );
    }
    if (data.containsKey('data_alvo')) {
      context.handle(
        _dataAlvoMeta,
        dataAlvo.isAcceptableOrUnknown(data['data_alvo']!, _dataAlvoMeta),
      );
    }
    if (data.containsKey('hora_notificacao_minutos')) {
      context.handle(
        _horaNotificacaoMinutosMeta,
        horaNotificacaoMinutos.isAcceptableOrUnknown(
          data['hora_notificacao_minutos']!,
          _horaNotificacaoMinutosMeta,
        ),
      );
    }
    if (data.containsKey('odometro_alvo_km')) {
      context.handle(
        _odometroAlvoKmMeta,
        odometroAlvoKm.isAcceptableOrUnknown(
          data['odometro_alvo_km']!,
          _odometroAlvoKmMeta,
        ),
      );
    }
    if (data.containsKey('antecedencia_dias')) {
      context.handle(
        _antecedenciaDiasMeta,
        antecedenciaDias.isAcceptableOrUnknown(
          data['antecedencia_dias']!,
          _antecedenciaDiasMeta,
        ),
      );
    }
    if (data.containsKey('antecedencia_km')) {
      context.handle(
        _antecedenciaKmMeta,
        antecedenciaKm.isAcceptableOrUnknown(
          data['antecedencia_km']!,
          _antecedenciaKmMeta,
        ),
      );
    }
    if (data.containsKey('recorrencia_dias')) {
      context.handle(
        _recorrenciaDiasMeta,
        recorrenciaDias.isAcceptableOrUnknown(
          data['recorrencia_dias']!,
          _recorrenciaDiasMeta,
        ),
      );
    }
    if (data.containsKey('recorrencia_meses')) {
      context.handle(
        _recorrenciaMesesMeta,
        recorrenciaMeses.isAcceptableOrUnknown(
          data['recorrencia_meses']!,
          _recorrenciaMesesMeta,
        ),
      );
    }
    if (data.containsKey('recorrencia_km')) {
      context.handle(
        _recorrenciaKmMeta,
        recorrenciaKm.isAcceptableOrUnknown(
          data['recorrencia_km']!,
          _recorrenciaKmMeta,
        ),
      );
    }
    if (data.containsKey('categoria_manutencao')) {
      context.handle(
        _categoriaManutencaoMeta,
        categoriaManutencao.isAcceptableOrUnknown(
          data['categoria_manutencao']!,
          _categoriaManutencaoMeta,
        ),
      );
    }
    if (data.containsKey('manutencao_origem_id')) {
      context.handle(
        _manutencaoOrigemIdMeta,
        manutencaoOrigemId.isAcceptableOrUnknown(
          data['manutencao_origem_id']!,
          _manutencaoOrigemIdMeta,
        ),
      );
    }
    if (data.containsKey('manutencao_conclusao_id')) {
      context.handle(
        _manutencaoConclusaoIdMeta,
        manutencaoConclusaoId.isAcceptableOrUnknown(
          data['manutencao_conclusao_id']!,
          _manutencaoConclusaoIdMeta,
        ),
      );
    }
    if (data.containsKey('lembrete_origem_id')) {
      context.handle(
        _lembreteOrigemIdMeta,
        lembreteOrigemId.isAcceptableOrUnknown(
          data['lembrete_origem_id']!,
          _lembreteOrigemIdMeta,
        ),
      );
    }
    if (data.containsKey('concluido_em')) {
      context.handle(
        _concluidoEmMeta,
        concluidoEm.isAcceptableOrUnknown(
          data['concluido_em']!,
          _concluidoEmMeta,
        ),
      );
    }
    if (data.containsKey('odometro_conclusao_km')) {
      context.handle(
        _odometroConclusaoKmMeta,
        odometroConclusaoKm.isAcceptableOrUnknown(
          data['odometro_conclusao_km']!,
          _odometroConclusaoKmMeta,
        ),
      );
    }
    if (data.containsKey('notificado_proximo_em')) {
      context.handle(
        _notificadoProximoEmMeta,
        notificadoProximoEm.isAcceptableOrUnknown(
          data['notificado_proximo_em']!,
          _notificadoProximoEmMeta,
        ),
      );
    }
    if (data.containsKey('notificado_vencido_em')) {
      context.handle(
        _notificadoVencidoEmMeta,
        notificadoVencidoEm.isAcceptableOrUnknown(
          data['notificado_vencido_em']!,
          _notificadoVencidoEmMeta,
        ),
      );
    }
    if (data.containsKey('revisao_criterios')) {
      context.handle(
        _revisaoCriteriosMeta,
        revisaoCriterios.isAcceptableOrUnknown(
          data['revisao_criterios']!,
          _revisaoCriteriosMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LembreteLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LembreteLinha(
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
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      atualizadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}atualizado_em'],
      )!,
      excluidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}excluido_em'],
      ),
      veiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}veiculo_id'],
      )!,
      titulo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}titulo'],
      )!,
      observacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao'],
      ),
      dataAlvo: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data_alvo'],
      ),
      horaNotificacaoMinutos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hora_notificacao_minutos'],
      )!,
      odometroAlvoKm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}odometro_alvo_km'],
      ),
      antecedenciaDias: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}antecedencia_dias'],
      ),
      antecedenciaKm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}antecedencia_km'],
      ),
      recorrenciaDias: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorrencia_dias'],
      ),
      recorrenciaMeses: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorrencia_meses'],
      ),
      recorrenciaKm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorrencia_km'],
      ),
      categoriaManutencao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoria_manutencao'],
      ),
      manutencaoOrigemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}manutencao_origem_id'],
      ),
      manutencaoConclusaoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}manutencao_conclusao_id'],
      ),
      lembreteOrigemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lembrete_origem_id'],
      ),
      concluidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}concluido_em'],
      ),
      odometroConclusaoKm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}odometro_conclusao_km'],
      ),
      notificadoProximoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}notificado_proximo_em'],
      ),
      notificadoVencidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}notificado_vencido_em'],
      ),
      revisaoCriterios: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revisao_criterios'],
      )!,
    );
  }

  @override
  $LembretesTable createAlias(String alias) {
    return $LembretesTable(attachedDatabase, alias);
  }
}

class LembreteLinha extends DataClass implements Insertable<LembreteLinha> {
  final String id;
  final String? issuer;
  final String? subject;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final DateTime? excluidoEm;
  final String veiculoId;
  final String titulo;
  final String? observacao;

  /// Data civil alvo normalizada para 00:00:00 (ou nula se somente por km).
  final DateTime? dataAlvo;

  /// Horário de notificação para critérios de data em minutos desde 00:00 (0..1439).
  final int horaNotificacaoMinutos;
  final int? odometroAlvoKm;

  /// Antecedência individual em dias (nula = desabilitada).
  final int? antecedenciaDias;

  /// Antecedência individual em km (nula = desabilitada).
  final int? antecedenciaKm;
  final int? recorrenciaDias;
  final int? recorrenciaMeses;
  final int? recorrenciaKm;
  final String? categoriaManutencao;
  final String? manutencaoOrigemId;
  final String? manutencaoConclusaoId;

  /// Aponta para o lembrete concluído que gerou este sucessor recorrente.
  final String? lembreteOrigemId;
  final DateTime? concluidoEm;
  final int? odometroConclusaoKm;

  /// Marcadores anti-duplicidade de notificações por odômetro (L3).
  final DateTime? notificadoProximoEm;
  final DateTime? notificadoVencidoEm;

  /// Revisão persistente de vigência do lembrete (metadado técnico local, não
  /// exportado em backup). Monotônica e nunca reutilizada: incrementa a cada
  /// mudança efetiva de critérios (data, hora, km, antecedências), conclusão,
  /// exclusão ou reativação. Entregas, agendamentos e marcações `notificado*`
  /// só valem para a revisão em que foram criados (A → B → A gera 3 revisões).
  final int revisaoCriterios;
  const LembreteLinha({
    required this.id,
    this.issuer,
    this.subject,
    required this.criadoEm,
    required this.atualizadoEm,
    this.excluidoEm,
    required this.veiculoId,
    required this.titulo,
    this.observacao,
    this.dataAlvo,
    required this.horaNotificacaoMinutos,
    this.odometroAlvoKm,
    this.antecedenciaDias,
    this.antecedenciaKm,
    this.recorrenciaDias,
    this.recorrenciaMeses,
    this.recorrenciaKm,
    this.categoriaManutencao,
    this.manutencaoOrigemId,
    this.manutencaoConclusaoId,
    this.lembreteOrigemId,
    this.concluidoEm,
    this.odometroConclusaoKm,
    this.notificadoProximoEm,
    this.notificadoVencidoEm,
    required this.revisaoCriterios,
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
    map['criado_em'] = Variable<DateTime>(criadoEm);
    map['atualizado_em'] = Variable<DateTime>(atualizadoEm);
    if (!nullToAbsent || excluidoEm != null) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm);
    }
    map['veiculo_id'] = Variable<String>(veiculoId);
    map['titulo'] = Variable<String>(titulo);
    if (!nullToAbsent || observacao != null) {
      map['observacao'] = Variable<String>(observacao);
    }
    if (!nullToAbsent || dataAlvo != null) {
      map['data_alvo'] = Variable<DateTime>(dataAlvo);
    }
    map['hora_notificacao_minutos'] = Variable<int>(horaNotificacaoMinutos);
    if (!nullToAbsent || odometroAlvoKm != null) {
      map['odometro_alvo_km'] = Variable<int>(odometroAlvoKm);
    }
    if (!nullToAbsent || antecedenciaDias != null) {
      map['antecedencia_dias'] = Variable<int>(antecedenciaDias);
    }
    if (!nullToAbsent || antecedenciaKm != null) {
      map['antecedencia_km'] = Variable<int>(antecedenciaKm);
    }
    if (!nullToAbsent || recorrenciaDias != null) {
      map['recorrencia_dias'] = Variable<int>(recorrenciaDias);
    }
    if (!nullToAbsent || recorrenciaMeses != null) {
      map['recorrencia_meses'] = Variable<int>(recorrenciaMeses);
    }
    if (!nullToAbsent || recorrenciaKm != null) {
      map['recorrencia_km'] = Variable<int>(recorrenciaKm);
    }
    if (!nullToAbsent || categoriaManutencao != null) {
      map['categoria_manutencao'] = Variable<String>(categoriaManutencao);
    }
    if (!nullToAbsent || manutencaoOrigemId != null) {
      map['manutencao_origem_id'] = Variable<String>(manutencaoOrigemId);
    }
    if (!nullToAbsent || manutencaoConclusaoId != null) {
      map['manutencao_conclusao_id'] = Variable<String>(manutencaoConclusaoId);
    }
    if (!nullToAbsent || lembreteOrigemId != null) {
      map['lembrete_origem_id'] = Variable<String>(lembreteOrigemId);
    }
    if (!nullToAbsent || concluidoEm != null) {
      map['concluido_em'] = Variable<DateTime>(concluidoEm);
    }
    if (!nullToAbsent || odometroConclusaoKm != null) {
      map['odometro_conclusao_km'] = Variable<int>(odometroConclusaoKm);
    }
    if (!nullToAbsent || notificadoProximoEm != null) {
      map['notificado_proximo_em'] = Variable<DateTime>(notificadoProximoEm);
    }
    if (!nullToAbsent || notificadoVencidoEm != null) {
      map['notificado_vencido_em'] = Variable<DateTime>(notificadoVencidoEm);
    }
    map['revisao_criterios'] = Variable<int>(revisaoCriterios);
    return map;
  }

  LembretesCompanion toCompanion(bool nullToAbsent) {
    return LembretesCompanion(
      id: Value(id),
      issuer: issuer == null && nullToAbsent
          ? const Value.absent()
          : Value(issuer),
      subject: subject == null && nullToAbsent
          ? const Value.absent()
          : Value(subject),
      criadoEm: Value(criadoEm),
      atualizadoEm: Value(atualizadoEm),
      excluidoEm: excluidoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(excluidoEm),
      veiculoId: Value(veiculoId),
      titulo: Value(titulo),
      observacao: observacao == null && nullToAbsent
          ? const Value.absent()
          : Value(observacao),
      dataAlvo: dataAlvo == null && nullToAbsent
          ? const Value.absent()
          : Value(dataAlvo),
      horaNotificacaoMinutos: Value(horaNotificacaoMinutos),
      odometroAlvoKm: odometroAlvoKm == null && nullToAbsent
          ? const Value.absent()
          : Value(odometroAlvoKm),
      antecedenciaDias: antecedenciaDias == null && nullToAbsent
          ? const Value.absent()
          : Value(antecedenciaDias),
      antecedenciaKm: antecedenciaKm == null && nullToAbsent
          ? const Value.absent()
          : Value(antecedenciaKm),
      recorrenciaDias: recorrenciaDias == null && nullToAbsent
          ? const Value.absent()
          : Value(recorrenciaDias),
      recorrenciaMeses: recorrenciaMeses == null && nullToAbsent
          ? const Value.absent()
          : Value(recorrenciaMeses),
      recorrenciaKm: recorrenciaKm == null && nullToAbsent
          ? const Value.absent()
          : Value(recorrenciaKm),
      categoriaManutencao: categoriaManutencao == null && nullToAbsent
          ? const Value.absent()
          : Value(categoriaManutencao),
      manutencaoOrigemId: manutencaoOrigemId == null && nullToAbsent
          ? const Value.absent()
          : Value(manutencaoOrigemId),
      manutencaoConclusaoId: manutencaoConclusaoId == null && nullToAbsent
          ? const Value.absent()
          : Value(manutencaoConclusaoId),
      lembreteOrigemId: lembreteOrigemId == null && nullToAbsent
          ? const Value.absent()
          : Value(lembreteOrigemId),
      concluidoEm: concluidoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(concluidoEm),
      odometroConclusaoKm: odometroConclusaoKm == null && nullToAbsent
          ? const Value.absent()
          : Value(odometroConclusaoKm),
      notificadoProximoEm: notificadoProximoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(notificadoProximoEm),
      notificadoVencidoEm: notificadoVencidoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(notificadoVencidoEm),
      revisaoCriterios: Value(revisaoCriterios),
    );
  }

  factory LembreteLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LembreteLinha(
      id: serializer.fromJson<String>(json['id']),
      issuer: serializer.fromJson<String?>(json['issuer']),
      subject: serializer.fromJson<String?>(json['subject']),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      atualizadoEm: serializer.fromJson<DateTime>(json['atualizadoEm']),
      excluidoEm: serializer.fromJson<DateTime?>(json['excluidoEm']),
      veiculoId: serializer.fromJson<String>(json['veiculoId']),
      titulo: serializer.fromJson<String>(json['titulo']),
      observacao: serializer.fromJson<String?>(json['observacao']),
      dataAlvo: serializer.fromJson<DateTime?>(json['dataAlvo']),
      horaNotificacaoMinutos: serializer.fromJson<int>(
        json['horaNotificacaoMinutos'],
      ),
      odometroAlvoKm: serializer.fromJson<int?>(json['odometroAlvoKm']),
      antecedenciaDias: serializer.fromJson<int?>(json['antecedenciaDias']),
      antecedenciaKm: serializer.fromJson<int?>(json['antecedenciaKm']),
      recorrenciaDias: serializer.fromJson<int?>(json['recorrenciaDias']),
      recorrenciaMeses: serializer.fromJson<int?>(json['recorrenciaMeses']),
      recorrenciaKm: serializer.fromJson<int?>(json['recorrenciaKm']),
      categoriaManutencao: serializer.fromJson<String?>(
        json['categoriaManutencao'],
      ),
      manutencaoOrigemId: serializer.fromJson<String?>(
        json['manutencaoOrigemId'],
      ),
      manutencaoConclusaoId: serializer.fromJson<String?>(
        json['manutencaoConclusaoId'],
      ),
      lembreteOrigemId: serializer.fromJson<String?>(json['lembreteOrigemId']),
      concluidoEm: serializer.fromJson<DateTime?>(json['concluidoEm']),
      odometroConclusaoKm: serializer.fromJson<int?>(
        json['odometroConclusaoKm'],
      ),
      notificadoProximoEm: serializer.fromJson<DateTime?>(
        json['notificadoProximoEm'],
      ),
      notificadoVencidoEm: serializer.fromJson<DateTime?>(
        json['notificadoVencidoEm'],
      ),
      revisaoCriterios: serializer.fromJson<int>(json['revisaoCriterios']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'issuer': serializer.toJson<String?>(issuer),
      'subject': serializer.toJson<String?>(subject),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'atualizadoEm': serializer.toJson<DateTime>(atualizadoEm),
      'excluidoEm': serializer.toJson<DateTime?>(excluidoEm),
      'veiculoId': serializer.toJson<String>(veiculoId),
      'titulo': serializer.toJson<String>(titulo),
      'observacao': serializer.toJson<String?>(observacao),
      'dataAlvo': serializer.toJson<DateTime?>(dataAlvo),
      'horaNotificacaoMinutos': serializer.toJson<int>(horaNotificacaoMinutos),
      'odometroAlvoKm': serializer.toJson<int?>(odometroAlvoKm),
      'antecedenciaDias': serializer.toJson<int?>(antecedenciaDias),
      'antecedenciaKm': serializer.toJson<int?>(antecedenciaKm),
      'recorrenciaDias': serializer.toJson<int?>(recorrenciaDias),
      'recorrenciaMeses': serializer.toJson<int?>(recorrenciaMeses),
      'recorrenciaKm': serializer.toJson<int?>(recorrenciaKm),
      'categoriaManutencao': serializer.toJson<String?>(categoriaManutencao),
      'manutencaoOrigemId': serializer.toJson<String?>(manutencaoOrigemId),
      'manutencaoConclusaoId': serializer.toJson<String?>(
        manutencaoConclusaoId,
      ),
      'lembreteOrigemId': serializer.toJson<String?>(lembreteOrigemId),
      'concluidoEm': serializer.toJson<DateTime?>(concluidoEm),
      'odometroConclusaoKm': serializer.toJson<int?>(odometroConclusaoKm),
      'notificadoProximoEm': serializer.toJson<DateTime?>(notificadoProximoEm),
      'notificadoVencidoEm': serializer.toJson<DateTime?>(notificadoVencidoEm),
      'revisaoCriterios': serializer.toJson<int>(revisaoCriterios),
    };
  }

  LembreteLinha copyWith({
    String? id,
    Value<String?> issuer = const Value.absent(),
    Value<String?> subject = const Value.absent(),
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    Value<DateTime?> excluidoEm = const Value.absent(),
    String? veiculoId,
    String? titulo,
    Value<String?> observacao = const Value.absent(),
    Value<DateTime?> dataAlvo = const Value.absent(),
    int? horaNotificacaoMinutos,
    Value<int?> odometroAlvoKm = const Value.absent(),
    Value<int?> antecedenciaDias = const Value.absent(),
    Value<int?> antecedenciaKm = const Value.absent(),
    Value<int?> recorrenciaDias = const Value.absent(),
    Value<int?> recorrenciaMeses = const Value.absent(),
    Value<int?> recorrenciaKm = const Value.absent(),
    Value<String?> categoriaManutencao = const Value.absent(),
    Value<String?> manutencaoOrigemId = const Value.absent(),
    Value<String?> manutencaoConclusaoId = const Value.absent(),
    Value<String?> lembreteOrigemId = const Value.absent(),
    Value<DateTime?> concluidoEm = const Value.absent(),
    Value<int?> odometroConclusaoKm = const Value.absent(),
    Value<DateTime?> notificadoProximoEm = const Value.absent(),
    Value<DateTime?> notificadoVencidoEm = const Value.absent(),
    int? revisaoCriterios,
  }) => LembreteLinha(
    id: id ?? this.id,
    issuer: issuer.present ? issuer.value : this.issuer,
    subject: subject.present ? subject.value : this.subject,
    criadoEm: criadoEm ?? this.criadoEm,
    atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    excluidoEm: excluidoEm.present ? excluidoEm.value : this.excluidoEm,
    veiculoId: veiculoId ?? this.veiculoId,
    titulo: titulo ?? this.titulo,
    observacao: observacao.present ? observacao.value : this.observacao,
    dataAlvo: dataAlvo.present ? dataAlvo.value : this.dataAlvo,
    horaNotificacaoMinutos:
        horaNotificacaoMinutos ?? this.horaNotificacaoMinutos,
    odometroAlvoKm: odometroAlvoKm.present
        ? odometroAlvoKm.value
        : this.odometroAlvoKm,
    antecedenciaDias: antecedenciaDias.present
        ? antecedenciaDias.value
        : this.antecedenciaDias,
    antecedenciaKm: antecedenciaKm.present
        ? antecedenciaKm.value
        : this.antecedenciaKm,
    recorrenciaDias: recorrenciaDias.present
        ? recorrenciaDias.value
        : this.recorrenciaDias,
    recorrenciaMeses: recorrenciaMeses.present
        ? recorrenciaMeses.value
        : this.recorrenciaMeses,
    recorrenciaKm: recorrenciaKm.present
        ? recorrenciaKm.value
        : this.recorrenciaKm,
    categoriaManutencao: categoriaManutencao.present
        ? categoriaManutencao.value
        : this.categoriaManutencao,
    manutencaoOrigemId: manutencaoOrigemId.present
        ? manutencaoOrigemId.value
        : this.manutencaoOrigemId,
    manutencaoConclusaoId: manutencaoConclusaoId.present
        ? manutencaoConclusaoId.value
        : this.manutencaoConclusaoId,
    lembreteOrigemId: lembreteOrigemId.present
        ? lembreteOrigemId.value
        : this.lembreteOrigemId,
    concluidoEm: concluidoEm.present ? concluidoEm.value : this.concluidoEm,
    odometroConclusaoKm: odometroConclusaoKm.present
        ? odometroConclusaoKm.value
        : this.odometroConclusaoKm,
    notificadoProximoEm: notificadoProximoEm.present
        ? notificadoProximoEm.value
        : this.notificadoProximoEm,
    notificadoVencidoEm: notificadoVencidoEm.present
        ? notificadoVencidoEm.value
        : this.notificadoVencidoEm,
    revisaoCriterios: revisaoCriterios ?? this.revisaoCriterios,
  );
  LembreteLinha copyWithCompanion(LembretesCompanion data) {
    return LembreteLinha(
      id: data.id.present ? data.id.value : this.id,
      issuer: data.issuer.present ? data.issuer.value : this.issuer,
      subject: data.subject.present ? data.subject.value : this.subject,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      atualizadoEm: data.atualizadoEm.present
          ? data.atualizadoEm.value
          : this.atualizadoEm,
      excluidoEm: data.excluidoEm.present
          ? data.excluidoEm.value
          : this.excluidoEm,
      veiculoId: data.veiculoId.present ? data.veiculoId.value : this.veiculoId,
      titulo: data.titulo.present ? data.titulo.value : this.titulo,
      observacao: data.observacao.present
          ? data.observacao.value
          : this.observacao,
      dataAlvo: data.dataAlvo.present ? data.dataAlvo.value : this.dataAlvo,
      horaNotificacaoMinutos: data.horaNotificacaoMinutos.present
          ? data.horaNotificacaoMinutos.value
          : this.horaNotificacaoMinutos,
      odometroAlvoKm: data.odometroAlvoKm.present
          ? data.odometroAlvoKm.value
          : this.odometroAlvoKm,
      antecedenciaDias: data.antecedenciaDias.present
          ? data.antecedenciaDias.value
          : this.antecedenciaDias,
      antecedenciaKm: data.antecedenciaKm.present
          ? data.antecedenciaKm.value
          : this.antecedenciaKm,
      recorrenciaDias: data.recorrenciaDias.present
          ? data.recorrenciaDias.value
          : this.recorrenciaDias,
      recorrenciaMeses: data.recorrenciaMeses.present
          ? data.recorrenciaMeses.value
          : this.recorrenciaMeses,
      recorrenciaKm: data.recorrenciaKm.present
          ? data.recorrenciaKm.value
          : this.recorrenciaKm,
      categoriaManutencao: data.categoriaManutencao.present
          ? data.categoriaManutencao.value
          : this.categoriaManutencao,
      manutencaoOrigemId: data.manutencaoOrigemId.present
          ? data.manutencaoOrigemId.value
          : this.manutencaoOrigemId,
      manutencaoConclusaoId: data.manutencaoConclusaoId.present
          ? data.manutencaoConclusaoId.value
          : this.manutencaoConclusaoId,
      lembreteOrigemId: data.lembreteOrigemId.present
          ? data.lembreteOrigemId.value
          : this.lembreteOrigemId,
      concluidoEm: data.concluidoEm.present
          ? data.concluidoEm.value
          : this.concluidoEm,
      odometroConclusaoKm: data.odometroConclusaoKm.present
          ? data.odometroConclusaoKm.value
          : this.odometroConclusaoKm,
      notificadoProximoEm: data.notificadoProximoEm.present
          ? data.notificadoProximoEm.value
          : this.notificadoProximoEm,
      notificadoVencidoEm: data.notificadoVencidoEm.present
          ? data.notificadoVencidoEm.value
          : this.notificadoVencidoEm,
      revisaoCriterios: data.revisaoCriterios.present
          ? data.revisaoCriterios.value
          : this.revisaoCriterios,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LembreteLinha(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('titulo: $titulo, ')
          ..write('observacao: $observacao, ')
          ..write('dataAlvo: $dataAlvo, ')
          ..write('horaNotificacaoMinutos: $horaNotificacaoMinutos, ')
          ..write('odometroAlvoKm: $odometroAlvoKm, ')
          ..write('antecedenciaDias: $antecedenciaDias, ')
          ..write('antecedenciaKm: $antecedenciaKm, ')
          ..write('recorrenciaDias: $recorrenciaDias, ')
          ..write('recorrenciaMeses: $recorrenciaMeses, ')
          ..write('recorrenciaKm: $recorrenciaKm, ')
          ..write('categoriaManutencao: $categoriaManutencao, ')
          ..write('manutencaoOrigemId: $manutencaoOrigemId, ')
          ..write('manutencaoConclusaoId: $manutencaoConclusaoId, ')
          ..write('lembreteOrigemId: $lembreteOrigemId, ')
          ..write('concluidoEm: $concluidoEm, ')
          ..write('odometroConclusaoKm: $odometroConclusaoKm, ')
          ..write('notificadoProximoEm: $notificadoProximoEm, ')
          ..write('notificadoVencidoEm: $notificadoVencidoEm, ')
          ..write('revisaoCriterios: $revisaoCriterios')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    titulo,
    observacao,
    dataAlvo,
    horaNotificacaoMinutos,
    odometroAlvoKm,
    antecedenciaDias,
    antecedenciaKm,
    recorrenciaDias,
    recorrenciaMeses,
    recorrenciaKm,
    categoriaManutencao,
    manutencaoOrigemId,
    manutencaoConclusaoId,
    lembreteOrigemId,
    concluidoEm,
    odometroConclusaoKm,
    notificadoProximoEm,
    notificadoVencidoEm,
    revisaoCriterios,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LembreteLinha &&
          other.id == this.id &&
          other.issuer == this.issuer &&
          other.subject == this.subject &&
          other.criadoEm == this.criadoEm &&
          other.atualizadoEm == this.atualizadoEm &&
          other.excluidoEm == this.excluidoEm &&
          other.veiculoId == this.veiculoId &&
          other.titulo == this.titulo &&
          other.observacao == this.observacao &&
          other.dataAlvo == this.dataAlvo &&
          other.horaNotificacaoMinutos == this.horaNotificacaoMinutos &&
          other.odometroAlvoKm == this.odometroAlvoKm &&
          other.antecedenciaDias == this.antecedenciaDias &&
          other.antecedenciaKm == this.antecedenciaKm &&
          other.recorrenciaDias == this.recorrenciaDias &&
          other.recorrenciaMeses == this.recorrenciaMeses &&
          other.recorrenciaKm == this.recorrenciaKm &&
          other.categoriaManutencao == this.categoriaManutencao &&
          other.manutencaoOrigemId == this.manutencaoOrigemId &&
          other.manutencaoConclusaoId == this.manutencaoConclusaoId &&
          other.lembreteOrigemId == this.lembreteOrigemId &&
          other.concluidoEm == this.concluidoEm &&
          other.odometroConclusaoKm == this.odometroConclusaoKm &&
          other.notificadoProximoEm == this.notificadoProximoEm &&
          other.notificadoVencidoEm == this.notificadoVencidoEm &&
          other.revisaoCriterios == this.revisaoCriterios);
}

class LembretesCompanion extends UpdateCompanion<LembreteLinha> {
  final Value<String> id;
  final Value<String?> issuer;
  final Value<String?> subject;
  final Value<DateTime> criadoEm;
  final Value<DateTime> atualizadoEm;
  final Value<DateTime?> excluidoEm;
  final Value<String> veiculoId;
  final Value<String> titulo;
  final Value<String?> observacao;
  final Value<DateTime?> dataAlvo;
  final Value<int> horaNotificacaoMinutos;
  final Value<int?> odometroAlvoKm;
  final Value<int?> antecedenciaDias;
  final Value<int?> antecedenciaKm;
  final Value<int?> recorrenciaDias;
  final Value<int?> recorrenciaMeses;
  final Value<int?> recorrenciaKm;
  final Value<String?> categoriaManutencao;
  final Value<String?> manutencaoOrigemId;
  final Value<String?> manutencaoConclusaoId;
  final Value<String?> lembreteOrigemId;
  final Value<DateTime?> concluidoEm;
  final Value<int?> odometroConclusaoKm;
  final Value<DateTime?> notificadoProximoEm;
  final Value<DateTime?> notificadoVencidoEm;
  final Value<int> revisaoCriterios;
  final Value<int> rowid;
  const LembretesCompanion({
    this.id = const Value.absent(),
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    this.veiculoId = const Value.absent(),
    this.titulo = const Value.absent(),
    this.observacao = const Value.absent(),
    this.dataAlvo = const Value.absent(),
    this.horaNotificacaoMinutos = const Value.absent(),
    this.odometroAlvoKm = const Value.absent(),
    this.antecedenciaDias = const Value.absent(),
    this.antecedenciaKm = const Value.absent(),
    this.recorrenciaDias = const Value.absent(),
    this.recorrenciaMeses = const Value.absent(),
    this.recorrenciaKm = const Value.absent(),
    this.categoriaManutencao = const Value.absent(),
    this.manutencaoOrigemId = const Value.absent(),
    this.manutencaoConclusaoId = const Value.absent(),
    this.lembreteOrigemId = const Value.absent(),
    this.concluidoEm = const Value.absent(),
    this.odometroConclusaoKm = const Value.absent(),
    this.notificadoProximoEm = const Value.absent(),
    this.notificadoVencidoEm = const Value.absent(),
    this.revisaoCriterios = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LembretesCompanion.insert({
    required String id,
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    required String veiculoId,
    required String titulo,
    this.observacao = const Value.absent(),
    this.dataAlvo = const Value.absent(),
    this.horaNotificacaoMinutos = const Value.absent(),
    this.odometroAlvoKm = const Value.absent(),
    this.antecedenciaDias = const Value.absent(),
    this.antecedenciaKm = const Value.absent(),
    this.recorrenciaDias = const Value.absent(),
    this.recorrenciaMeses = const Value.absent(),
    this.recorrenciaKm = const Value.absent(),
    this.categoriaManutencao = const Value.absent(),
    this.manutencaoOrigemId = const Value.absent(),
    this.manutencaoConclusaoId = const Value.absent(),
    this.lembreteOrigemId = const Value.absent(),
    this.concluidoEm = const Value.absent(),
    this.odometroConclusaoKm = const Value.absent(),
    this.notificadoProximoEm = const Value.absent(),
    this.notificadoVencidoEm = const Value.absent(),
    this.revisaoCriterios = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       veiculoId = Value(veiculoId),
       titulo = Value(titulo);
  static Insertable<LembreteLinha> custom({
    Expression<String>? id,
    Expression<String>? issuer,
    Expression<String>? subject,
    Expression<DateTime>? criadoEm,
    Expression<DateTime>? atualizadoEm,
    Expression<DateTime>? excluidoEm,
    Expression<String>? veiculoId,
    Expression<String>? titulo,
    Expression<String>? observacao,
    Expression<DateTime>? dataAlvo,
    Expression<int>? horaNotificacaoMinutos,
    Expression<int>? odometroAlvoKm,
    Expression<int>? antecedenciaDias,
    Expression<int>? antecedenciaKm,
    Expression<int>? recorrenciaDias,
    Expression<int>? recorrenciaMeses,
    Expression<int>? recorrenciaKm,
    Expression<String>? categoriaManutencao,
    Expression<String>? manutencaoOrigemId,
    Expression<String>? manutencaoConclusaoId,
    Expression<String>? lembreteOrigemId,
    Expression<DateTime>? concluidoEm,
    Expression<int>? odometroConclusaoKm,
    Expression<DateTime>? notificadoProximoEm,
    Expression<DateTime>? notificadoVencidoEm,
    Expression<int>? revisaoCriterios,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (issuer != null) 'issuer': issuer,
      if (subject != null) 'subject': subject,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (atualizadoEm != null) 'atualizado_em': atualizadoEm,
      if (excluidoEm != null) 'excluido_em': excluidoEm,
      if (veiculoId != null) 'veiculo_id': veiculoId,
      if (titulo != null) 'titulo': titulo,
      if (observacao != null) 'observacao': observacao,
      if (dataAlvo != null) 'data_alvo': dataAlvo,
      if (horaNotificacaoMinutos != null)
        'hora_notificacao_minutos': horaNotificacaoMinutos,
      if (odometroAlvoKm != null) 'odometro_alvo_km': odometroAlvoKm,
      if (antecedenciaDias != null) 'antecedencia_dias': antecedenciaDias,
      if (antecedenciaKm != null) 'antecedencia_km': antecedenciaKm,
      if (recorrenciaDias != null) 'recorrencia_dias': recorrenciaDias,
      if (recorrenciaMeses != null) 'recorrencia_meses': recorrenciaMeses,
      if (recorrenciaKm != null) 'recorrencia_km': recorrenciaKm,
      if (categoriaManutencao != null)
        'categoria_manutencao': categoriaManutencao,
      if (manutencaoOrigemId != null)
        'manutencao_origem_id': manutencaoOrigemId,
      if (manutencaoConclusaoId != null)
        'manutencao_conclusao_id': manutencaoConclusaoId,
      if (lembreteOrigemId != null) 'lembrete_origem_id': lembreteOrigemId,
      if (concluidoEm != null) 'concluido_em': concluidoEm,
      if (odometroConclusaoKm != null)
        'odometro_conclusao_km': odometroConclusaoKm,
      if (notificadoProximoEm != null)
        'notificado_proximo_em': notificadoProximoEm,
      if (notificadoVencidoEm != null)
        'notificado_vencido_em': notificadoVencidoEm,
      if (revisaoCriterios != null) 'revisao_criterios': revisaoCriterios,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LembretesCompanion copyWith({
    Value<String>? id,
    Value<String?>? issuer,
    Value<String?>? subject,
    Value<DateTime>? criadoEm,
    Value<DateTime>? atualizadoEm,
    Value<DateTime?>? excluidoEm,
    Value<String>? veiculoId,
    Value<String>? titulo,
    Value<String?>? observacao,
    Value<DateTime?>? dataAlvo,
    Value<int>? horaNotificacaoMinutos,
    Value<int?>? odometroAlvoKm,
    Value<int?>? antecedenciaDias,
    Value<int?>? antecedenciaKm,
    Value<int?>? recorrenciaDias,
    Value<int?>? recorrenciaMeses,
    Value<int?>? recorrenciaKm,
    Value<String?>? categoriaManutencao,
    Value<String?>? manutencaoOrigemId,
    Value<String?>? manutencaoConclusaoId,
    Value<String?>? lembreteOrigemId,
    Value<DateTime?>? concluidoEm,
    Value<int?>? odometroConclusaoKm,
    Value<DateTime?>? notificadoProximoEm,
    Value<DateTime?>? notificadoVencidoEm,
    Value<int>? revisaoCriterios,
    Value<int>? rowid,
  }) {
    return LembretesCompanion(
      id: id ?? this.id,
      issuer: issuer ?? this.issuer,
      subject: subject ?? this.subject,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      excluidoEm: excluidoEm ?? this.excluidoEm,
      veiculoId: veiculoId ?? this.veiculoId,
      titulo: titulo ?? this.titulo,
      observacao: observacao ?? this.observacao,
      dataAlvo: dataAlvo ?? this.dataAlvo,
      horaNotificacaoMinutos:
          horaNotificacaoMinutos ?? this.horaNotificacaoMinutos,
      odometroAlvoKm: odometroAlvoKm ?? this.odometroAlvoKm,
      antecedenciaDias: antecedenciaDias ?? this.antecedenciaDias,
      antecedenciaKm: antecedenciaKm ?? this.antecedenciaKm,
      recorrenciaDias: recorrenciaDias ?? this.recorrenciaDias,
      recorrenciaMeses: recorrenciaMeses ?? this.recorrenciaMeses,
      recorrenciaKm: recorrenciaKm ?? this.recorrenciaKm,
      categoriaManutencao: categoriaManutencao ?? this.categoriaManutencao,
      manutencaoOrigemId: manutencaoOrigemId ?? this.manutencaoOrigemId,
      manutencaoConclusaoId:
          manutencaoConclusaoId ?? this.manutencaoConclusaoId,
      lembreteOrigemId: lembreteOrigemId ?? this.lembreteOrigemId,
      concluidoEm: concluidoEm ?? this.concluidoEm,
      odometroConclusaoKm: odometroConclusaoKm ?? this.odometroConclusaoKm,
      notificadoProximoEm: notificadoProximoEm ?? this.notificadoProximoEm,
      notificadoVencidoEm: notificadoVencidoEm ?? this.notificadoVencidoEm,
      revisaoCriterios: revisaoCriterios ?? this.revisaoCriterios,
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
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (atualizadoEm.present) {
      map['atualizado_em'] = Variable<DateTime>(atualizadoEm.value);
    }
    if (excluidoEm.present) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm.value);
    }
    if (veiculoId.present) {
      map['veiculo_id'] = Variable<String>(veiculoId.value);
    }
    if (titulo.present) {
      map['titulo'] = Variable<String>(titulo.value);
    }
    if (observacao.present) {
      map['observacao'] = Variable<String>(observacao.value);
    }
    if (dataAlvo.present) {
      map['data_alvo'] = Variable<DateTime>(dataAlvo.value);
    }
    if (horaNotificacaoMinutos.present) {
      map['hora_notificacao_minutos'] = Variable<int>(
        horaNotificacaoMinutos.value,
      );
    }
    if (odometroAlvoKm.present) {
      map['odometro_alvo_km'] = Variable<int>(odometroAlvoKm.value);
    }
    if (antecedenciaDias.present) {
      map['antecedencia_dias'] = Variable<int>(antecedenciaDias.value);
    }
    if (antecedenciaKm.present) {
      map['antecedencia_km'] = Variable<int>(antecedenciaKm.value);
    }
    if (recorrenciaDias.present) {
      map['recorrencia_dias'] = Variable<int>(recorrenciaDias.value);
    }
    if (recorrenciaMeses.present) {
      map['recorrencia_meses'] = Variable<int>(recorrenciaMeses.value);
    }
    if (recorrenciaKm.present) {
      map['recorrencia_km'] = Variable<int>(recorrenciaKm.value);
    }
    if (categoriaManutencao.present) {
      map['categoria_manutencao'] = Variable<String>(categoriaManutencao.value);
    }
    if (manutencaoOrigemId.present) {
      map['manutencao_origem_id'] = Variable<String>(manutencaoOrigemId.value);
    }
    if (manutencaoConclusaoId.present) {
      map['manutencao_conclusao_id'] = Variable<String>(
        manutencaoConclusaoId.value,
      );
    }
    if (lembreteOrigemId.present) {
      map['lembrete_origem_id'] = Variable<String>(lembreteOrigemId.value);
    }
    if (concluidoEm.present) {
      map['concluido_em'] = Variable<DateTime>(concluidoEm.value);
    }
    if (odometroConclusaoKm.present) {
      map['odometro_conclusao_km'] = Variable<int>(odometroConclusaoKm.value);
    }
    if (notificadoProximoEm.present) {
      map['notificado_proximo_em'] = Variable<DateTime>(
        notificadoProximoEm.value,
      );
    }
    if (notificadoVencidoEm.present) {
      map['notificado_vencido_em'] = Variable<DateTime>(
        notificadoVencidoEm.value,
      );
    }
    if (revisaoCriterios.present) {
      map['revisao_criterios'] = Variable<int>(revisaoCriterios.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LembretesCompanion(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('titulo: $titulo, ')
          ..write('observacao: $observacao, ')
          ..write('dataAlvo: $dataAlvo, ')
          ..write('horaNotificacaoMinutos: $horaNotificacaoMinutos, ')
          ..write('odometroAlvoKm: $odometroAlvoKm, ')
          ..write('antecedenciaDias: $antecedenciaDias, ')
          ..write('antecedenciaKm: $antecedenciaKm, ')
          ..write('recorrenciaDias: $recorrenciaDias, ')
          ..write('recorrenciaMeses: $recorrenciaMeses, ')
          ..write('recorrenciaKm: $recorrenciaKm, ')
          ..write('categoriaManutencao: $categoriaManutencao, ')
          ..write('manutencaoOrigemId: $manutencaoOrigemId, ')
          ..write('manutencaoConclusaoId: $manutencaoConclusaoId, ')
          ..write('lembreteOrigemId: $lembreteOrigemId, ')
          ..write('concluidoEm: $concluidoEm, ')
          ..write('odometroConclusaoKm: $odometroConclusaoKm, ')
          ..write('notificadoProximoEm: $notificadoProximoEm, ')
          ..write('notificadoVencidoEm: $notificadoVencidoEm, ')
          ..write('revisaoCriterios: $revisaoCriterios, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificacoesLembretesTable extends NotificacoesLembretes
    with TableInfo<$NotificacoesLembretesTable, NotificacaoLembreteLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificacoesLembretesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _escopoContaMeta = const VerificationMeta(
    'escopoConta',
  );
  @override
  late final GeneratedColumn<String> escopoConta = GeneratedColumn<String>(
    'escopo_conta',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lembreteIdMeta = const VerificationMeta(
    'lembreteId',
  );
  @override
  late final GeneratedColumn<String> lembreteId = GeneratedColumn<String>(
    'lembrete_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _criterioMeta = const VerificationMeta(
    'criterio',
  );
  @override
  late final GeneratedColumn<String> criterio = GeneratedColumn<String>(
    'criterio',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _estagioMeta = const VerificationMeta(
    'estagio',
  );
  @override
  late final GeneratedColumn<String> estagio = GeneratedColumn<String>(
    'estagio',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _agendadaParaMeta = const VerificationMeta(
    'agendadaPara',
  );
  @override
  late final GeneratedColumn<DateTime> agendadaPara = GeneratedColumn<DateTime>(
    'agendada_para',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fusoHorarioMeta = const VerificationMeta(
    'fusoHorario',
  );
  @override
  late final GeneratedColumn<String> fusoHorario = GeneratedColumn<String>(
    'fuso_horario',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _offsetMinutosMeta = const VerificationMeta(
    'offsetMinutos',
  );
  @override
  late final GeneratedColumn<int> offsetMinutos = GeneratedColumn<int>(
    'offset_minutos',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revisaoCriteriosMeta = const VerificationMeta(
    'revisaoCriterios',
  );
  @override
  late final GeneratedColumn<int> revisaoCriterios = GeneratedColumn<int>(
    'revisao_criterios',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tituloMeta = const VerificationMeta('titulo');
  @override
  late final GeneratedColumn<String> titulo = GeneratedColumn<String>(
    'titulo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _corpoMeta = const VerificationMeta('corpo');
  @override
  late final GeneratedColumn<String> corpo = GeneratedColumn<String>(
    'corpo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _entregueEmMeta = const VerificationMeta(
    'entregueEm',
  );
  @override
  late final GeneratedColumn<DateTime> entregueEm = GeneratedColumn<DateTime>(
    'entregue_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    escopoConta,
    lembreteId,
    criterio,
    estagio,
    agendadaPara,
    fusoHorario,
    offsetMinutos,
    revisaoCriterios,
    titulo,
    corpo,
    entregueEm,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notificacoes_lembretes';
  @override
  VerificationContext validateIntegrity(
    Insertable<NotificacaoLembreteLinha> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('escopo_conta')) {
      context.handle(
        _escopoContaMeta,
        escopoConta.isAcceptableOrUnknown(
          data['escopo_conta']!,
          _escopoContaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_escopoContaMeta);
    }
    if (data.containsKey('lembrete_id')) {
      context.handle(
        _lembreteIdMeta,
        lembreteId.isAcceptableOrUnknown(data['lembrete_id']!, _lembreteIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lembreteIdMeta);
    }
    if (data.containsKey('criterio')) {
      context.handle(
        _criterioMeta,
        criterio.isAcceptableOrUnknown(data['criterio']!, _criterioMeta),
      );
    } else if (isInserting) {
      context.missing(_criterioMeta);
    }
    if (data.containsKey('estagio')) {
      context.handle(
        _estagioMeta,
        estagio.isAcceptableOrUnknown(data['estagio']!, _estagioMeta),
      );
    } else if (isInserting) {
      context.missing(_estagioMeta);
    }
    if (data.containsKey('agendada_para')) {
      context.handle(
        _agendadaParaMeta,
        agendadaPara.isAcceptableOrUnknown(
          data['agendada_para']!,
          _agendadaParaMeta,
        ),
      );
    }
    if (data.containsKey('fuso_horario')) {
      context.handle(
        _fusoHorarioMeta,
        fusoHorario.isAcceptableOrUnknown(
          data['fuso_horario']!,
          _fusoHorarioMeta,
        ),
      );
    }
    if (data.containsKey('offset_minutos')) {
      context.handle(
        _offsetMinutosMeta,
        offsetMinutos.isAcceptableOrUnknown(
          data['offset_minutos']!,
          _offsetMinutosMeta,
        ),
      );
    }
    if (data.containsKey('revisao_criterios')) {
      context.handle(
        _revisaoCriteriosMeta,
        revisaoCriterios.isAcceptableOrUnknown(
          data['revisao_criterios']!,
          _revisaoCriteriosMeta,
        ),
      );
    }
    if (data.containsKey('titulo')) {
      context.handle(
        _tituloMeta,
        titulo.isAcceptableOrUnknown(data['titulo']!, _tituloMeta),
      );
    }
    if (data.containsKey('corpo')) {
      context.handle(
        _corpoMeta,
        corpo.isAcceptableOrUnknown(data['corpo']!, _corpoMeta),
      );
    }
    if (data.containsKey('entregue_em')) {
      context.handle(
        _entregueEmMeta,
        entregueEm.isAcceptableOrUnknown(data['entregue_em']!, _entregueEmMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NotificacaoLembreteLinha map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificacaoLembreteLinha(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      escopoConta: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}escopo_conta'],
      )!,
      lembreteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lembrete_id'],
      )!,
      criterio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}criterio'],
      )!,
      estagio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estagio'],
      )!,
      agendadaPara: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}agendada_para'],
      ),
      fusoHorario: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fuso_horario'],
      ),
      offsetMinutos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_minutos'],
      ),
      revisaoCriterios: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revisao_criterios'],
      ),
      titulo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}titulo'],
      ),
      corpo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corpo'],
      ),
      entregueEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}entregue_em'],
      ),
    );
  }

  @override
  $NotificacoesLembretesTable createAlias(String alias) {
    return $NotificacoesLembretesTable(attachedDatabase, alias);
  }
}

class NotificacaoLembreteLinha extends DataClass
    implements Insertable<NotificacaoLembreteLinha> {
  /// ID único persistente gerado pelo SQLite (`INTEGER PRIMARY KEY AUTOINCREMENT`).
  final int id;

  /// Chave de escopo de conta (`''` para garagem local; `'$issuer\u001f$subject'` para conta).
  final String escopoConta;
  final String lembreteId;

  /// Critério que originou a notificação: `'data'` ou `'odometro'`.
  final String criterio;

  /// Estágio do aviso: `'proximo'` ou `'vencido'`.
  final String estagio;

  /// Instante agendado (para critério `'data'`; nulo para disparo imediato por odômetro).
  final DateTime? agendadaPara;

  /// Identificador IANA usado ao agendar (ex.: `'America/Sao_Paulo'`).
  final String? fusoHorario;

  /// Offset UTC em minutos no momento do agendamento (detecta mudança de relógio/DST).
  final int? offsetMinutos;

  /// Revisão dos critérios (`lembretes.revisao_criterios`) vigente quando a
  /// alocação foi criada. Nula ou diferente da revisão vigente = obsoleta.
  final int? revisaoCriterios;

  /// Título e corpo agendados para detectar edição sem reagendar o que não mudou.
  final String? titulo;
  final String? corpo;

  /// Preenchido quando entregue imediatamente por odômetro ou já disparado.
  final DateTime? entregueEm;
  const NotificacaoLembreteLinha({
    required this.id,
    required this.escopoConta,
    required this.lembreteId,
    required this.criterio,
    required this.estagio,
    this.agendadaPara,
    this.fusoHorario,
    this.offsetMinutos,
    this.revisaoCriterios,
    this.titulo,
    this.corpo,
    this.entregueEm,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['escopo_conta'] = Variable<String>(escopoConta);
    map['lembrete_id'] = Variable<String>(lembreteId);
    map['criterio'] = Variable<String>(criterio);
    map['estagio'] = Variable<String>(estagio);
    if (!nullToAbsent || agendadaPara != null) {
      map['agendada_para'] = Variable<DateTime>(agendadaPara);
    }
    if (!nullToAbsent || fusoHorario != null) {
      map['fuso_horario'] = Variable<String>(fusoHorario);
    }
    if (!nullToAbsent || offsetMinutos != null) {
      map['offset_minutos'] = Variable<int>(offsetMinutos);
    }
    if (!nullToAbsent || revisaoCriterios != null) {
      map['revisao_criterios'] = Variable<int>(revisaoCriterios);
    }
    if (!nullToAbsent || titulo != null) {
      map['titulo'] = Variable<String>(titulo);
    }
    if (!nullToAbsent || corpo != null) {
      map['corpo'] = Variable<String>(corpo);
    }
    if (!nullToAbsent || entregueEm != null) {
      map['entregue_em'] = Variable<DateTime>(entregueEm);
    }
    return map;
  }

  NotificacoesLembretesCompanion toCompanion(bool nullToAbsent) {
    return NotificacoesLembretesCompanion(
      id: Value(id),
      escopoConta: Value(escopoConta),
      lembreteId: Value(lembreteId),
      criterio: Value(criterio),
      estagio: Value(estagio),
      agendadaPara: agendadaPara == null && nullToAbsent
          ? const Value.absent()
          : Value(agendadaPara),
      fusoHorario: fusoHorario == null && nullToAbsent
          ? const Value.absent()
          : Value(fusoHorario),
      offsetMinutos: offsetMinutos == null && nullToAbsent
          ? const Value.absent()
          : Value(offsetMinutos),
      revisaoCriterios: revisaoCriterios == null && nullToAbsent
          ? const Value.absent()
          : Value(revisaoCriterios),
      titulo: titulo == null && nullToAbsent
          ? const Value.absent()
          : Value(titulo),
      corpo: corpo == null && nullToAbsent
          ? const Value.absent()
          : Value(corpo),
      entregueEm: entregueEm == null && nullToAbsent
          ? const Value.absent()
          : Value(entregueEm),
    );
  }

  factory NotificacaoLembreteLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificacaoLembreteLinha(
      id: serializer.fromJson<int>(json['id']),
      escopoConta: serializer.fromJson<String>(json['escopoConta']),
      lembreteId: serializer.fromJson<String>(json['lembreteId']),
      criterio: serializer.fromJson<String>(json['criterio']),
      estagio: serializer.fromJson<String>(json['estagio']),
      agendadaPara: serializer.fromJson<DateTime?>(json['agendadaPara']),
      fusoHorario: serializer.fromJson<String?>(json['fusoHorario']),
      offsetMinutos: serializer.fromJson<int?>(json['offsetMinutos']),
      revisaoCriterios: serializer.fromJson<int?>(json['revisaoCriterios']),
      titulo: serializer.fromJson<String?>(json['titulo']),
      corpo: serializer.fromJson<String?>(json['corpo']),
      entregueEm: serializer.fromJson<DateTime?>(json['entregueEm']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'escopoConta': serializer.toJson<String>(escopoConta),
      'lembreteId': serializer.toJson<String>(lembreteId),
      'criterio': serializer.toJson<String>(criterio),
      'estagio': serializer.toJson<String>(estagio),
      'agendadaPara': serializer.toJson<DateTime?>(agendadaPara),
      'fusoHorario': serializer.toJson<String?>(fusoHorario),
      'offsetMinutos': serializer.toJson<int?>(offsetMinutos),
      'revisaoCriterios': serializer.toJson<int?>(revisaoCriterios),
      'titulo': serializer.toJson<String?>(titulo),
      'corpo': serializer.toJson<String?>(corpo),
      'entregueEm': serializer.toJson<DateTime?>(entregueEm),
    };
  }

  NotificacaoLembreteLinha copyWith({
    int? id,
    String? escopoConta,
    String? lembreteId,
    String? criterio,
    String? estagio,
    Value<DateTime?> agendadaPara = const Value.absent(),
    Value<String?> fusoHorario = const Value.absent(),
    Value<int?> offsetMinutos = const Value.absent(),
    Value<int?> revisaoCriterios = const Value.absent(),
    Value<String?> titulo = const Value.absent(),
    Value<String?> corpo = const Value.absent(),
    Value<DateTime?> entregueEm = const Value.absent(),
  }) => NotificacaoLembreteLinha(
    id: id ?? this.id,
    escopoConta: escopoConta ?? this.escopoConta,
    lembreteId: lembreteId ?? this.lembreteId,
    criterio: criterio ?? this.criterio,
    estagio: estagio ?? this.estagio,
    agendadaPara: agendadaPara.present ? agendadaPara.value : this.agendadaPara,
    fusoHorario: fusoHorario.present ? fusoHorario.value : this.fusoHorario,
    offsetMinutos: offsetMinutos.present
        ? offsetMinutos.value
        : this.offsetMinutos,
    revisaoCriterios: revisaoCriterios.present
        ? revisaoCriterios.value
        : this.revisaoCriterios,
    titulo: titulo.present ? titulo.value : this.titulo,
    corpo: corpo.present ? corpo.value : this.corpo,
    entregueEm: entregueEm.present ? entregueEm.value : this.entregueEm,
  );
  NotificacaoLembreteLinha copyWithCompanion(
    NotificacoesLembretesCompanion data,
  ) {
    return NotificacaoLembreteLinha(
      id: data.id.present ? data.id.value : this.id,
      escopoConta: data.escopoConta.present
          ? data.escopoConta.value
          : this.escopoConta,
      lembreteId: data.lembreteId.present
          ? data.lembreteId.value
          : this.lembreteId,
      criterio: data.criterio.present ? data.criterio.value : this.criterio,
      estagio: data.estagio.present ? data.estagio.value : this.estagio,
      agendadaPara: data.agendadaPara.present
          ? data.agendadaPara.value
          : this.agendadaPara,
      fusoHorario: data.fusoHorario.present
          ? data.fusoHorario.value
          : this.fusoHorario,
      offsetMinutos: data.offsetMinutos.present
          ? data.offsetMinutos.value
          : this.offsetMinutos,
      revisaoCriterios: data.revisaoCriterios.present
          ? data.revisaoCriterios.value
          : this.revisaoCriterios,
      titulo: data.titulo.present ? data.titulo.value : this.titulo,
      corpo: data.corpo.present ? data.corpo.value : this.corpo,
      entregueEm: data.entregueEm.present
          ? data.entregueEm.value
          : this.entregueEm,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificacaoLembreteLinha(')
          ..write('id: $id, ')
          ..write('escopoConta: $escopoConta, ')
          ..write('lembreteId: $lembreteId, ')
          ..write('criterio: $criterio, ')
          ..write('estagio: $estagio, ')
          ..write('agendadaPara: $agendadaPara, ')
          ..write('fusoHorario: $fusoHorario, ')
          ..write('offsetMinutos: $offsetMinutos, ')
          ..write('revisaoCriterios: $revisaoCriterios, ')
          ..write('titulo: $titulo, ')
          ..write('corpo: $corpo, ')
          ..write('entregueEm: $entregueEm')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    escopoConta,
    lembreteId,
    criterio,
    estagio,
    agendadaPara,
    fusoHorario,
    offsetMinutos,
    revisaoCriterios,
    titulo,
    corpo,
    entregueEm,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificacaoLembreteLinha &&
          other.id == this.id &&
          other.escopoConta == this.escopoConta &&
          other.lembreteId == this.lembreteId &&
          other.criterio == this.criterio &&
          other.estagio == this.estagio &&
          other.agendadaPara == this.agendadaPara &&
          other.fusoHorario == this.fusoHorario &&
          other.offsetMinutos == this.offsetMinutos &&
          other.revisaoCriterios == this.revisaoCriterios &&
          other.titulo == this.titulo &&
          other.corpo == this.corpo &&
          other.entregueEm == this.entregueEm);
}

class NotificacoesLembretesCompanion
    extends UpdateCompanion<NotificacaoLembreteLinha> {
  final Value<int> id;
  final Value<String> escopoConta;
  final Value<String> lembreteId;
  final Value<String> criterio;
  final Value<String> estagio;
  final Value<DateTime?> agendadaPara;
  final Value<String?> fusoHorario;
  final Value<int?> offsetMinutos;
  final Value<int?> revisaoCriterios;
  final Value<String?> titulo;
  final Value<String?> corpo;
  final Value<DateTime?> entregueEm;
  const NotificacoesLembretesCompanion({
    this.id = const Value.absent(),
    this.escopoConta = const Value.absent(),
    this.lembreteId = const Value.absent(),
    this.criterio = const Value.absent(),
    this.estagio = const Value.absent(),
    this.agendadaPara = const Value.absent(),
    this.fusoHorario = const Value.absent(),
    this.offsetMinutos = const Value.absent(),
    this.revisaoCriterios = const Value.absent(),
    this.titulo = const Value.absent(),
    this.corpo = const Value.absent(),
    this.entregueEm = const Value.absent(),
  });
  NotificacoesLembretesCompanion.insert({
    this.id = const Value.absent(),
    required String escopoConta,
    required String lembreteId,
    required String criterio,
    required String estagio,
    this.agendadaPara = const Value.absent(),
    this.fusoHorario = const Value.absent(),
    this.offsetMinutos = const Value.absent(),
    this.revisaoCriterios = const Value.absent(),
    this.titulo = const Value.absent(),
    this.corpo = const Value.absent(),
    this.entregueEm = const Value.absent(),
  }) : escopoConta = Value(escopoConta),
       lembreteId = Value(lembreteId),
       criterio = Value(criterio),
       estagio = Value(estagio);
  static Insertable<NotificacaoLembreteLinha> custom({
    Expression<int>? id,
    Expression<String>? escopoConta,
    Expression<String>? lembreteId,
    Expression<String>? criterio,
    Expression<String>? estagio,
    Expression<DateTime>? agendadaPara,
    Expression<String>? fusoHorario,
    Expression<int>? offsetMinutos,
    Expression<int>? revisaoCriterios,
    Expression<String>? titulo,
    Expression<String>? corpo,
    Expression<DateTime>? entregueEm,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (escopoConta != null) 'escopo_conta': escopoConta,
      if (lembreteId != null) 'lembrete_id': lembreteId,
      if (criterio != null) 'criterio': criterio,
      if (estagio != null) 'estagio': estagio,
      if (agendadaPara != null) 'agendada_para': agendadaPara,
      if (fusoHorario != null) 'fuso_horario': fusoHorario,
      if (offsetMinutos != null) 'offset_minutos': offsetMinutos,
      if (revisaoCriterios != null) 'revisao_criterios': revisaoCriterios,
      if (titulo != null) 'titulo': titulo,
      if (corpo != null) 'corpo': corpo,
      if (entregueEm != null) 'entregue_em': entregueEm,
    });
  }

  NotificacoesLembretesCompanion copyWith({
    Value<int>? id,
    Value<String>? escopoConta,
    Value<String>? lembreteId,
    Value<String>? criterio,
    Value<String>? estagio,
    Value<DateTime?>? agendadaPara,
    Value<String?>? fusoHorario,
    Value<int?>? offsetMinutos,
    Value<int?>? revisaoCriterios,
    Value<String?>? titulo,
    Value<String?>? corpo,
    Value<DateTime?>? entregueEm,
  }) {
    return NotificacoesLembretesCompanion(
      id: id ?? this.id,
      escopoConta: escopoConta ?? this.escopoConta,
      lembreteId: lembreteId ?? this.lembreteId,
      criterio: criterio ?? this.criterio,
      estagio: estagio ?? this.estagio,
      agendadaPara: agendadaPara ?? this.agendadaPara,
      fusoHorario: fusoHorario ?? this.fusoHorario,
      offsetMinutos: offsetMinutos ?? this.offsetMinutos,
      revisaoCriterios: revisaoCriterios ?? this.revisaoCriterios,
      titulo: titulo ?? this.titulo,
      corpo: corpo ?? this.corpo,
      entregueEm: entregueEm ?? this.entregueEm,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (escopoConta.present) {
      map['escopo_conta'] = Variable<String>(escopoConta.value);
    }
    if (lembreteId.present) {
      map['lembrete_id'] = Variable<String>(lembreteId.value);
    }
    if (criterio.present) {
      map['criterio'] = Variable<String>(criterio.value);
    }
    if (estagio.present) {
      map['estagio'] = Variable<String>(estagio.value);
    }
    if (agendadaPara.present) {
      map['agendada_para'] = Variable<DateTime>(agendadaPara.value);
    }
    if (fusoHorario.present) {
      map['fuso_horario'] = Variable<String>(fusoHorario.value);
    }
    if (offsetMinutos.present) {
      map['offset_minutos'] = Variable<int>(offsetMinutos.value);
    }
    if (revisaoCriterios.present) {
      map['revisao_criterios'] = Variable<int>(revisaoCriterios.value);
    }
    if (titulo.present) {
      map['titulo'] = Variable<String>(titulo.value);
    }
    if (corpo.present) {
      map['corpo'] = Variable<String>(corpo.value);
    }
    if (entregueEm.present) {
      map['entregue_em'] = Variable<DateTime>(entregueEm.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificacoesLembretesCompanion(')
          ..write('id: $id, ')
          ..write('escopoConta: $escopoConta, ')
          ..write('lembreteId: $lembreteId, ')
          ..write('criterio: $criterio, ')
          ..write('estagio: $estagio, ')
          ..write('agendadaPara: $agendadaPara, ')
          ..write('fusoHorario: $fusoHorario, ')
          ..write('offsetMinutos: $offsetMinutos, ')
          ..write('revisaoCriterios: $revisaoCriterios, ')
          ..write('titulo: $titulo, ')
          ..write('corpo: $corpo, ')
          ..write('entregueEm: $entregueEm')
          ..write(')'))
        .toString();
  }
}

class $EstadoNotificacoesEscopoTable extends EstadoNotificacoesEscopo
    with
        TableInfo<
          $EstadoNotificacoesEscopoTable,
          EstadoNotificacoesEscopoLinha
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EstadoNotificacoesEscopoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _escopoContaMeta = const VerificationMeta(
    'escopoConta',
  );
  @override
  late final GeneratedColumn<String> escopoConta = GeneratedColumn<String>(
    'escopo_conta',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _escopoOpacoMeta = const VerificationMeta(
    'escopoOpaco',
  );
  @override
  late final GeneratedColumn<String> escopoOpaco = GeneratedColumn<String>(
    'escopo_opaco',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _geracaoRestauracaoMeta =
      const VerificationMeta('geracaoRestauracao');
  @override
  late final GeneratedColumn<int> geracaoRestauracao = GeneratedColumn<int>(
    'geracao_restauracao',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _geracaoReconciliadaMeta =
      const VerificationMeta('geracaoReconciliada');
  @override
  late final GeneratedColumn<int> geracaoReconciliada = GeneratedColumn<int>(
    'geracao_reconciliada',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    escopoConta,
    escopoOpaco,
    geracaoRestauracao,
    geracaoReconciliada,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'estado_notificacoes_escopo';
  @override
  VerificationContext validateIntegrity(
    Insertable<EstadoNotificacoesEscopoLinha> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('escopo_conta')) {
      context.handle(
        _escopoContaMeta,
        escopoConta.isAcceptableOrUnknown(
          data['escopo_conta']!,
          _escopoContaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_escopoContaMeta);
    }
    if (data.containsKey('escopo_opaco')) {
      context.handle(
        _escopoOpacoMeta,
        escopoOpaco.isAcceptableOrUnknown(
          data['escopo_opaco']!,
          _escopoOpacoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_escopoOpacoMeta);
    }
    if (data.containsKey('geracao_restauracao')) {
      context.handle(
        _geracaoRestauracaoMeta,
        geracaoRestauracao.isAcceptableOrUnknown(
          data['geracao_restauracao']!,
          _geracaoRestauracaoMeta,
        ),
      );
    }
    if (data.containsKey('geracao_reconciliada')) {
      context.handle(
        _geracaoReconciliadaMeta,
        geracaoReconciliada.isAcceptableOrUnknown(
          data['geracao_reconciliada']!,
          _geracaoReconciliadaMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {escopoConta};
  @override
  EstadoNotificacoesEscopoLinha map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EstadoNotificacoesEscopoLinha(
      escopoConta: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}escopo_conta'],
      )!,
      escopoOpaco: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}escopo_opaco'],
      )!,
      geracaoRestauracao: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}geracao_restauracao'],
      )!,
      geracaoReconciliada: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}geracao_reconciliada'],
      )!,
    );
  }

  @override
  $EstadoNotificacoesEscopoTable createAlias(String alias) {
    return $EstadoNotificacoesEscopoTable(attachedDatabase, alias);
  }
}

class EstadoNotificacoesEscopoLinha extends DataClass
    implements Insertable<EstadoNotificacoesEscopoLinha> {
  final String escopoConta;
  final String escopoOpaco;
  final int geracaoRestauracao;
  final int geracaoReconciliada;
  const EstadoNotificacoesEscopoLinha({
    required this.escopoConta,
    required this.escopoOpaco,
    required this.geracaoRestauracao,
    required this.geracaoReconciliada,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['escopo_conta'] = Variable<String>(escopoConta);
    map['escopo_opaco'] = Variable<String>(escopoOpaco);
    map['geracao_restauracao'] = Variable<int>(geracaoRestauracao);
    map['geracao_reconciliada'] = Variable<int>(geracaoReconciliada);
    return map;
  }

  EstadoNotificacoesEscopoCompanion toCompanion(bool nullToAbsent) {
    return EstadoNotificacoesEscopoCompanion(
      escopoConta: Value(escopoConta),
      escopoOpaco: Value(escopoOpaco),
      geracaoRestauracao: Value(geracaoRestauracao),
      geracaoReconciliada: Value(geracaoReconciliada),
    );
  }

  factory EstadoNotificacoesEscopoLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EstadoNotificacoesEscopoLinha(
      escopoConta: serializer.fromJson<String>(json['escopoConta']),
      escopoOpaco: serializer.fromJson<String>(json['escopoOpaco']),
      geracaoRestauracao: serializer.fromJson<int>(json['geracaoRestauracao']),
      geracaoReconciliada: serializer.fromJson<int>(
        json['geracaoReconciliada'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'escopoConta': serializer.toJson<String>(escopoConta),
      'escopoOpaco': serializer.toJson<String>(escopoOpaco),
      'geracaoRestauracao': serializer.toJson<int>(geracaoRestauracao),
      'geracaoReconciliada': serializer.toJson<int>(geracaoReconciliada),
    };
  }

  EstadoNotificacoesEscopoLinha copyWith({
    String? escopoConta,
    String? escopoOpaco,
    int? geracaoRestauracao,
    int? geracaoReconciliada,
  }) => EstadoNotificacoesEscopoLinha(
    escopoConta: escopoConta ?? this.escopoConta,
    escopoOpaco: escopoOpaco ?? this.escopoOpaco,
    geracaoRestauracao: geracaoRestauracao ?? this.geracaoRestauracao,
    geracaoReconciliada: geracaoReconciliada ?? this.geracaoReconciliada,
  );
  EstadoNotificacoesEscopoLinha copyWithCompanion(
    EstadoNotificacoesEscopoCompanion data,
  ) {
    return EstadoNotificacoesEscopoLinha(
      escopoConta: data.escopoConta.present
          ? data.escopoConta.value
          : this.escopoConta,
      escopoOpaco: data.escopoOpaco.present
          ? data.escopoOpaco.value
          : this.escopoOpaco,
      geracaoRestauracao: data.geracaoRestauracao.present
          ? data.geracaoRestauracao.value
          : this.geracaoRestauracao,
      geracaoReconciliada: data.geracaoReconciliada.present
          ? data.geracaoReconciliada.value
          : this.geracaoReconciliada,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EstadoNotificacoesEscopoLinha(')
          ..write('escopoConta: $escopoConta, ')
          ..write('escopoOpaco: $escopoOpaco, ')
          ..write('geracaoRestauracao: $geracaoRestauracao, ')
          ..write('geracaoReconciliada: $geracaoReconciliada')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    escopoConta,
    escopoOpaco,
    geracaoRestauracao,
    geracaoReconciliada,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EstadoNotificacoesEscopoLinha &&
          other.escopoConta == this.escopoConta &&
          other.escopoOpaco == this.escopoOpaco &&
          other.geracaoRestauracao == this.geracaoRestauracao &&
          other.geracaoReconciliada == this.geracaoReconciliada);
}

class EstadoNotificacoesEscopoCompanion
    extends UpdateCompanion<EstadoNotificacoesEscopoLinha> {
  final Value<String> escopoConta;
  final Value<String> escopoOpaco;
  final Value<int> geracaoRestauracao;
  final Value<int> geracaoReconciliada;
  final Value<int> rowid;
  const EstadoNotificacoesEscopoCompanion({
    this.escopoConta = const Value.absent(),
    this.escopoOpaco = const Value.absent(),
    this.geracaoRestauracao = const Value.absent(),
    this.geracaoReconciliada = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EstadoNotificacoesEscopoCompanion.insert({
    required String escopoConta,
    required String escopoOpaco,
    this.geracaoRestauracao = const Value.absent(),
    this.geracaoReconciliada = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : escopoConta = Value(escopoConta),
       escopoOpaco = Value(escopoOpaco);
  static Insertable<EstadoNotificacoesEscopoLinha> custom({
    Expression<String>? escopoConta,
    Expression<String>? escopoOpaco,
    Expression<int>? geracaoRestauracao,
    Expression<int>? geracaoReconciliada,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (escopoConta != null) 'escopo_conta': escopoConta,
      if (escopoOpaco != null) 'escopo_opaco': escopoOpaco,
      if (geracaoRestauracao != null) 'geracao_restauracao': geracaoRestauracao,
      if (geracaoReconciliada != null)
        'geracao_reconciliada': geracaoReconciliada,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EstadoNotificacoesEscopoCompanion copyWith({
    Value<String>? escopoConta,
    Value<String>? escopoOpaco,
    Value<int>? geracaoRestauracao,
    Value<int>? geracaoReconciliada,
    Value<int>? rowid,
  }) {
    return EstadoNotificacoesEscopoCompanion(
      escopoConta: escopoConta ?? this.escopoConta,
      escopoOpaco: escopoOpaco ?? this.escopoOpaco,
      geracaoRestauracao: geracaoRestauracao ?? this.geracaoRestauracao,
      geracaoReconciliada: geracaoReconciliada ?? this.geracaoReconciliada,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (escopoConta.present) {
      map['escopo_conta'] = Variable<String>(escopoConta.value);
    }
    if (escopoOpaco.present) {
      map['escopo_opaco'] = Variable<String>(escopoOpaco.value);
    }
    if (geracaoRestauracao.present) {
      map['geracao_restauracao'] = Variable<int>(geracaoRestauracao.value);
    }
    if (geracaoReconciliada.present) {
      map['geracao_reconciliada'] = Variable<int>(geracaoReconciliada.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EstadoNotificacoesEscopoCompanion(')
          ..write('escopoConta: $escopoConta, ')
          ..write('escopoOpaco: $escopoOpaco, ')
          ..write('geracaoRestauracao: $geracaoRestauracao, ')
          ..write('geracaoReconciliada: $geracaoReconciliada, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriasFinanceirasTable extends CategoriasFinanceiras
    with TableInfo<$CategoriasFinanceirasTable, CategoriaFinanceiraLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriasFinanceirasTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _excluidoEmMeta = const VerificationMeta(
    'excluidoEm',
  );
  @override
  late final GeneratedColumn<DateTime> excluidoEm = GeneratedColumn<DateTime>(
    'excluido_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  @override
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomeMeta = const VerificationMeta('nome');
  @override
  late final GeneratedColumn<String> nome = GeneratedColumn<String>(
    'nome',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomeNormalizadoMeta = const VerificationMeta(
    'nomeNormalizado',
  );
  @override
  late final GeneratedColumn<String> nomeNormalizado = GeneratedColumn<String>(
    'nome_normalizado',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ativaMeta = const VerificationMeta('ativa');
  @override
  late final GeneratedColumn<bool> ativa = GeneratedColumn<bool>(
    'ativa',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ativa" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    tipo,
    nome,
    nomeNormalizado,
    ativa,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categorias_financeiras';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoriaFinanceiraLinha> instance, {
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
    if (data.containsKey('excluido_em')) {
      context.handle(
        _excluidoEmMeta,
        excluidoEm.isAcceptableOrUnknown(data['excluido_em']!, _excluidoEmMeta),
      );
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoMeta);
    }
    if (data.containsKey('nome')) {
      context.handle(
        _nomeMeta,
        nome.isAcceptableOrUnknown(data['nome']!, _nomeMeta),
      );
    } else if (isInserting) {
      context.missing(_nomeMeta);
    }
    if (data.containsKey('nome_normalizado')) {
      context.handle(
        _nomeNormalizadoMeta,
        nomeNormalizado.isAcceptableOrUnknown(
          data['nome_normalizado']!,
          _nomeNormalizadoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nomeNormalizadoMeta);
    }
    if (data.containsKey('ativa')) {
      context.handle(
        _ativaMeta,
        ativa.isAcceptableOrUnknown(data['ativa']!, _ativaMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoriaFinanceiraLinha map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoriaFinanceiraLinha(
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
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      atualizadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}atualizado_em'],
      )!,
      excluidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}excluido_em'],
      ),
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      nome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome'],
      )!,
      nomeNormalizado: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome_normalizado'],
      )!,
      ativa: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ativa'],
      )!,
    );
  }

  @override
  $CategoriasFinanceirasTable createAlias(String alias) {
    return $CategoriasFinanceirasTable(attachedDatabase, alias);
  }
}

class CategoriaFinanceiraLinha extends DataClass
    implements Insertable<CategoriaFinanceiraLinha> {
  final String id;
  final String? issuer;
  final String? subject;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final DateTime? excluidoEm;

  /// `despesa` ou `receita`.
  final String tipo;
  final String nome;
  final String nomeNormalizado;
  final bool ativa;
  const CategoriaFinanceiraLinha({
    required this.id,
    this.issuer,
    this.subject,
    required this.criadoEm,
    required this.atualizadoEm,
    this.excluidoEm,
    required this.tipo,
    required this.nome,
    required this.nomeNormalizado,
    required this.ativa,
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
    map['criado_em'] = Variable<DateTime>(criadoEm);
    map['atualizado_em'] = Variable<DateTime>(atualizadoEm);
    if (!nullToAbsent || excluidoEm != null) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm);
    }
    map['tipo'] = Variable<String>(tipo);
    map['nome'] = Variable<String>(nome);
    map['nome_normalizado'] = Variable<String>(nomeNormalizado);
    map['ativa'] = Variable<bool>(ativa);
    return map;
  }

  CategoriasFinanceirasCompanion toCompanion(bool nullToAbsent) {
    return CategoriasFinanceirasCompanion(
      id: Value(id),
      issuer: issuer == null && nullToAbsent
          ? const Value.absent()
          : Value(issuer),
      subject: subject == null && nullToAbsent
          ? const Value.absent()
          : Value(subject),
      criadoEm: Value(criadoEm),
      atualizadoEm: Value(atualizadoEm),
      excluidoEm: excluidoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(excluidoEm),
      tipo: Value(tipo),
      nome: Value(nome),
      nomeNormalizado: Value(nomeNormalizado),
      ativa: Value(ativa),
    );
  }

  factory CategoriaFinanceiraLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoriaFinanceiraLinha(
      id: serializer.fromJson<String>(json['id']),
      issuer: serializer.fromJson<String?>(json['issuer']),
      subject: serializer.fromJson<String?>(json['subject']),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      atualizadoEm: serializer.fromJson<DateTime>(json['atualizadoEm']),
      excluidoEm: serializer.fromJson<DateTime?>(json['excluidoEm']),
      tipo: serializer.fromJson<String>(json['tipo']),
      nome: serializer.fromJson<String>(json['nome']),
      nomeNormalizado: serializer.fromJson<String>(json['nomeNormalizado']),
      ativa: serializer.fromJson<bool>(json['ativa']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'issuer': serializer.toJson<String?>(issuer),
      'subject': serializer.toJson<String?>(subject),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'atualizadoEm': serializer.toJson<DateTime>(atualizadoEm),
      'excluidoEm': serializer.toJson<DateTime?>(excluidoEm),
      'tipo': serializer.toJson<String>(tipo),
      'nome': serializer.toJson<String>(nome),
      'nomeNormalizado': serializer.toJson<String>(nomeNormalizado),
      'ativa': serializer.toJson<bool>(ativa),
    };
  }

  CategoriaFinanceiraLinha copyWith({
    String? id,
    Value<String?> issuer = const Value.absent(),
    Value<String?> subject = const Value.absent(),
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    Value<DateTime?> excluidoEm = const Value.absent(),
    String? tipo,
    String? nome,
    String? nomeNormalizado,
    bool? ativa,
  }) => CategoriaFinanceiraLinha(
    id: id ?? this.id,
    issuer: issuer.present ? issuer.value : this.issuer,
    subject: subject.present ? subject.value : this.subject,
    criadoEm: criadoEm ?? this.criadoEm,
    atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    excluidoEm: excluidoEm.present ? excluidoEm.value : this.excluidoEm,
    tipo: tipo ?? this.tipo,
    nome: nome ?? this.nome,
    nomeNormalizado: nomeNormalizado ?? this.nomeNormalizado,
    ativa: ativa ?? this.ativa,
  );
  CategoriaFinanceiraLinha copyWithCompanion(
    CategoriasFinanceirasCompanion data,
  ) {
    return CategoriaFinanceiraLinha(
      id: data.id.present ? data.id.value : this.id,
      issuer: data.issuer.present ? data.issuer.value : this.issuer,
      subject: data.subject.present ? data.subject.value : this.subject,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      atualizadoEm: data.atualizadoEm.present
          ? data.atualizadoEm.value
          : this.atualizadoEm,
      excluidoEm: data.excluidoEm.present
          ? data.excluidoEm.value
          : this.excluidoEm,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      nome: data.nome.present ? data.nome.value : this.nome,
      nomeNormalizado: data.nomeNormalizado.present
          ? data.nomeNormalizado.value
          : this.nomeNormalizado,
      ativa: data.ativa.present ? data.ativa.value : this.ativa,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoriaFinanceiraLinha(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('tipo: $tipo, ')
          ..write('nome: $nome, ')
          ..write('nomeNormalizado: $nomeNormalizado, ')
          ..write('ativa: $ativa')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    tipo,
    nome,
    nomeNormalizado,
    ativa,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoriaFinanceiraLinha &&
          other.id == this.id &&
          other.issuer == this.issuer &&
          other.subject == this.subject &&
          other.criadoEm == this.criadoEm &&
          other.atualizadoEm == this.atualizadoEm &&
          other.excluidoEm == this.excluidoEm &&
          other.tipo == this.tipo &&
          other.nome == this.nome &&
          other.nomeNormalizado == this.nomeNormalizado &&
          other.ativa == this.ativa);
}

class CategoriasFinanceirasCompanion
    extends UpdateCompanion<CategoriaFinanceiraLinha> {
  final Value<String> id;
  final Value<String?> issuer;
  final Value<String?> subject;
  final Value<DateTime> criadoEm;
  final Value<DateTime> atualizadoEm;
  final Value<DateTime?> excluidoEm;
  final Value<String> tipo;
  final Value<String> nome;
  final Value<String> nomeNormalizado;
  final Value<bool> ativa;
  final Value<int> rowid;
  const CategoriasFinanceirasCompanion({
    this.id = const Value.absent(),
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    this.tipo = const Value.absent(),
    this.nome = const Value.absent(),
    this.nomeNormalizado = const Value.absent(),
    this.ativa = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriasFinanceirasCompanion.insert({
    required String id,
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    required String tipo,
    required String nome,
    required String nomeNormalizado,
    this.ativa = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tipo = Value(tipo),
       nome = Value(nome),
       nomeNormalizado = Value(nomeNormalizado);
  static Insertable<CategoriaFinanceiraLinha> custom({
    Expression<String>? id,
    Expression<String>? issuer,
    Expression<String>? subject,
    Expression<DateTime>? criadoEm,
    Expression<DateTime>? atualizadoEm,
    Expression<DateTime>? excluidoEm,
    Expression<String>? tipo,
    Expression<String>? nome,
    Expression<String>? nomeNormalizado,
    Expression<bool>? ativa,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (issuer != null) 'issuer': issuer,
      if (subject != null) 'subject': subject,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (atualizadoEm != null) 'atualizado_em': atualizadoEm,
      if (excluidoEm != null) 'excluido_em': excluidoEm,
      if (tipo != null) 'tipo': tipo,
      if (nome != null) 'nome': nome,
      if (nomeNormalizado != null) 'nome_normalizado': nomeNormalizado,
      if (ativa != null) 'ativa': ativa,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriasFinanceirasCompanion copyWith({
    Value<String>? id,
    Value<String?>? issuer,
    Value<String?>? subject,
    Value<DateTime>? criadoEm,
    Value<DateTime>? atualizadoEm,
    Value<DateTime?>? excluidoEm,
    Value<String>? tipo,
    Value<String>? nome,
    Value<String>? nomeNormalizado,
    Value<bool>? ativa,
    Value<int>? rowid,
  }) {
    return CategoriasFinanceirasCompanion(
      id: id ?? this.id,
      issuer: issuer ?? this.issuer,
      subject: subject ?? this.subject,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      excluidoEm: excluidoEm ?? this.excluidoEm,
      tipo: tipo ?? this.tipo,
      nome: nome ?? this.nome,
      nomeNormalizado: nomeNormalizado ?? this.nomeNormalizado,
      ativa: ativa ?? this.ativa,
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
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (atualizadoEm.present) {
      map['atualizado_em'] = Variable<DateTime>(atualizadoEm.value);
    }
    if (excluidoEm.present) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (nome.present) {
      map['nome'] = Variable<String>(nome.value);
    }
    if (nomeNormalizado.present) {
      map['nome_normalizado'] = Variable<String>(nomeNormalizado.value);
    }
    if (ativa.present) {
      map['ativa'] = Variable<bool>(ativa.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriasFinanceirasCompanion(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('tipo: $tipo, ')
          ..write('nome: $nome, ')
          ..write('nomeNormalizado: $nomeNormalizado, ')
          ..write('ativa: $ativa, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DespesasTable extends Despesas
    with TableInfo<$DespesasTable, DespesaLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DespesasTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _excluidoEmMeta = const VerificationMeta(
    'excluidoEm',
  );
  @override
  late final GeneratedColumn<DateTime> excluidoEm = GeneratedColumn<DateTime>(
    'excluido_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _veiculoIdMeta = const VerificationMeta(
    'veiculoId',
  );
  @override
  late final GeneratedColumn<String> veiculoId = GeneratedColumn<String>(
    'veiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataHoraMeta = const VerificationMeta(
    'dataHora',
  );
  @override
  late final GeneratedColumn<DateTime> dataHora = GeneratedColumn<DateTime>(
    'data_hora',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoriaPadraoMeta = const VerificationMeta(
    'categoriaPadrao',
  );
  @override
  late final GeneratedColumn<String> categoriaPadrao = GeneratedColumn<String>(
    'categoria_padrao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoriaIdMeta = const VerificationMeta(
    'categoriaId',
  );
  @override
  late final GeneratedColumn<String> categoriaId = GeneratedColumn<String>(
    'categoria_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descricaoMeta = const VerificationMeta(
    'descricao',
  );
  @override
  late final GeneratedColumn<String> descricao = GeneratedColumn<String>(
    'descricao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _valorCentavosMeta = const VerificationMeta(
    'valorCentavos',
  );
  @override
  late final GeneratedColumn<int> valorCentavos = GeneratedColumn<int>(
    'valor_centavos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formaPagamentoMeta = const VerificationMeta(
    'formaPagamento',
  );
  @override
  late final GeneratedColumn<String> formaPagamento = GeneratedColumn<String>(
    'forma_pagamento',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _estabelecimentoMeta = const VerificationMeta(
    'estabelecimento',
  );
  @override
  late final GeneratedColumn<String> estabelecimento = GeneratedColumn<String>(
    'estabelecimento',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _observacaoMeta = const VerificationMeta(
    'observacao',
  );
  @override
  late final GeneratedColumn<String> observacao = GeneratedColumn<String>(
    'observacao',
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
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    dataHora,
    categoriaPadrao,
    categoriaId,
    descricao,
    valorCentavos,
    formaPagamento,
    estabelecimento,
    observacao,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'despesas';
  @override
  VerificationContext validateIntegrity(
    Insertable<DespesaLinha> instance, {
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
    if (data.containsKey('excluido_em')) {
      context.handle(
        _excluidoEmMeta,
        excluidoEm.isAcceptableOrUnknown(data['excluido_em']!, _excluidoEmMeta),
      );
    }
    if (data.containsKey('veiculo_id')) {
      context.handle(
        _veiculoIdMeta,
        veiculoId.isAcceptableOrUnknown(data['veiculo_id']!, _veiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_veiculoIdMeta);
    }
    if (data.containsKey('data_hora')) {
      context.handle(
        _dataHoraMeta,
        dataHora.isAcceptableOrUnknown(data['data_hora']!, _dataHoraMeta),
      );
    } else if (isInserting) {
      context.missing(_dataHoraMeta);
    }
    if (data.containsKey('categoria_padrao')) {
      context.handle(
        _categoriaPadraoMeta,
        categoriaPadrao.isAcceptableOrUnknown(
          data['categoria_padrao']!,
          _categoriaPadraoMeta,
        ),
      );
    }
    if (data.containsKey('categoria_id')) {
      context.handle(
        _categoriaIdMeta,
        categoriaId.isAcceptableOrUnknown(
          data['categoria_id']!,
          _categoriaIdMeta,
        ),
      );
    }
    if (data.containsKey('descricao')) {
      context.handle(
        _descricaoMeta,
        descricao.isAcceptableOrUnknown(data['descricao']!, _descricaoMeta),
      );
    }
    if (data.containsKey('valor_centavos')) {
      context.handle(
        _valorCentavosMeta,
        valorCentavos.isAcceptableOrUnknown(
          data['valor_centavos']!,
          _valorCentavosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_valorCentavosMeta);
    }
    if (data.containsKey('forma_pagamento')) {
      context.handle(
        _formaPagamentoMeta,
        formaPagamento.isAcceptableOrUnknown(
          data['forma_pagamento']!,
          _formaPagamentoMeta,
        ),
      );
    }
    if (data.containsKey('estabelecimento')) {
      context.handle(
        _estabelecimentoMeta,
        estabelecimento.isAcceptableOrUnknown(
          data['estabelecimento']!,
          _estabelecimentoMeta,
        ),
      );
    }
    if (data.containsKey('observacao')) {
      context.handle(
        _observacaoMeta,
        observacao.isAcceptableOrUnknown(data['observacao']!, _observacaoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DespesaLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DespesaLinha(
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
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      atualizadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}atualizado_em'],
      )!,
      excluidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}excluido_em'],
      ),
      veiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}veiculo_id'],
      )!,
      dataHora: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data_hora'],
      )!,
      categoriaPadrao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoria_padrao'],
      ),
      categoriaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoria_id'],
      ),
      descricao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descricao'],
      ),
      valorCentavos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valor_centavos'],
      )!,
      formaPagamento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}forma_pagamento'],
      ),
      estabelecimento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}estabelecimento'],
      ),
      observacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao'],
      ),
    );
  }

  @override
  $DespesasTable createAlias(String alias) {
    return $DespesasTable(attachedDatabase, alias);
  }
}

class DespesaLinha extends DataClass implements Insertable<DespesaLinha> {
  final String id;
  final String? issuer;
  final String? subject;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final DateTime? excluidoEm;
  final String veiculoId;
  final DateTime dataHora;
  final String? categoriaPadrao;
  final String? categoriaId;
  final String? descricao;
  final int valorCentavos;
  final String? formaPagamento;
  final String? estabelecimento;
  final String? observacao;
  const DespesaLinha({
    required this.id,
    this.issuer,
    this.subject,
    required this.criadoEm,
    required this.atualizadoEm,
    this.excluidoEm,
    required this.veiculoId,
    required this.dataHora,
    this.categoriaPadrao,
    this.categoriaId,
    this.descricao,
    required this.valorCentavos,
    this.formaPagamento,
    this.estabelecimento,
    this.observacao,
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
    map['criado_em'] = Variable<DateTime>(criadoEm);
    map['atualizado_em'] = Variable<DateTime>(atualizadoEm);
    if (!nullToAbsent || excluidoEm != null) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm);
    }
    map['veiculo_id'] = Variable<String>(veiculoId);
    map['data_hora'] = Variable<DateTime>(dataHora);
    if (!nullToAbsent || categoriaPadrao != null) {
      map['categoria_padrao'] = Variable<String>(categoriaPadrao);
    }
    if (!nullToAbsent || categoriaId != null) {
      map['categoria_id'] = Variable<String>(categoriaId);
    }
    if (!nullToAbsent || descricao != null) {
      map['descricao'] = Variable<String>(descricao);
    }
    map['valor_centavos'] = Variable<int>(valorCentavos);
    if (!nullToAbsent || formaPagamento != null) {
      map['forma_pagamento'] = Variable<String>(formaPagamento);
    }
    if (!nullToAbsent || estabelecimento != null) {
      map['estabelecimento'] = Variable<String>(estabelecimento);
    }
    if (!nullToAbsent || observacao != null) {
      map['observacao'] = Variable<String>(observacao);
    }
    return map;
  }

  DespesasCompanion toCompanion(bool nullToAbsent) {
    return DespesasCompanion(
      id: Value(id),
      issuer: issuer == null && nullToAbsent
          ? const Value.absent()
          : Value(issuer),
      subject: subject == null && nullToAbsent
          ? const Value.absent()
          : Value(subject),
      criadoEm: Value(criadoEm),
      atualizadoEm: Value(atualizadoEm),
      excluidoEm: excluidoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(excluidoEm),
      veiculoId: Value(veiculoId),
      dataHora: Value(dataHora),
      categoriaPadrao: categoriaPadrao == null && nullToAbsent
          ? const Value.absent()
          : Value(categoriaPadrao),
      categoriaId: categoriaId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoriaId),
      descricao: descricao == null && nullToAbsent
          ? const Value.absent()
          : Value(descricao),
      valorCentavos: Value(valorCentavos),
      formaPagamento: formaPagamento == null && nullToAbsent
          ? const Value.absent()
          : Value(formaPagamento),
      estabelecimento: estabelecimento == null && nullToAbsent
          ? const Value.absent()
          : Value(estabelecimento),
      observacao: observacao == null && nullToAbsent
          ? const Value.absent()
          : Value(observacao),
    );
  }

  factory DespesaLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DespesaLinha(
      id: serializer.fromJson<String>(json['id']),
      issuer: serializer.fromJson<String?>(json['issuer']),
      subject: serializer.fromJson<String?>(json['subject']),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      atualizadoEm: serializer.fromJson<DateTime>(json['atualizadoEm']),
      excluidoEm: serializer.fromJson<DateTime?>(json['excluidoEm']),
      veiculoId: serializer.fromJson<String>(json['veiculoId']),
      dataHora: serializer.fromJson<DateTime>(json['dataHora']),
      categoriaPadrao: serializer.fromJson<String?>(json['categoriaPadrao']),
      categoriaId: serializer.fromJson<String?>(json['categoriaId']),
      descricao: serializer.fromJson<String?>(json['descricao']),
      valorCentavos: serializer.fromJson<int>(json['valorCentavos']),
      formaPagamento: serializer.fromJson<String?>(json['formaPagamento']),
      estabelecimento: serializer.fromJson<String?>(json['estabelecimento']),
      observacao: serializer.fromJson<String?>(json['observacao']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'issuer': serializer.toJson<String?>(issuer),
      'subject': serializer.toJson<String?>(subject),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'atualizadoEm': serializer.toJson<DateTime>(atualizadoEm),
      'excluidoEm': serializer.toJson<DateTime?>(excluidoEm),
      'veiculoId': serializer.toJson<String>(veiculoId),
      'dataHora': serializer.toJson<DateTime>(dataHora),
      'categoriaPadrao': serializer.toJson<String?>(categoriaPadrao),
      'categoriaId': serializer.toJson<String?>(categoriaId),
      'descricao': serializer.toJson<String?>(descricao),
      'valorCentavos': serializer.toJson<int>(valorCentavos),
      'formaPagamento': serializer.toJson<String?>(formaPagamento),
      'estabelecimento': serializer.toJson<String?>(estabelecimento),
      'observacao': serializer.toJson<String?>(observacao),
    };
  }

  DespesaLinha copyWith({
    String? id,
    Value<String?> issuer = const Value.absent(),
    Value<String?> subject = const Value.absent(),
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    Value<DateTime?> excluidoEm = const Value.absent(),
    String? veiculoId,
    DateTime? dataHora,
    Value<String?> categoriaPadrao = const Value.absent(),
    Value<String?> categoriaId = const Value.absent(),
    Value<String?> descricao = const Value.absent(),
    int? valorCentavos,
    Value<String?> formaPagamento = const Value.absent(),
    Value<String?> estabelecimento = const Value.absent(),
    Value<String?> observacao = const Value.absent(),
  }) => DespesaLinha(
    id: id ?? this.id,
    issuer: issuer.present ? issuer.value : this.issuer,
    subject: subject.present ? subject.value : this.subject,
    criadoEm: criadoEm ?? this.criadoEm,
    atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    excluidoEm: excluidoEm.present ? excluidoEm.value : this.excluidoEm,
    veiculoId: veiculoId ?? this.veiculoId,
    dataHora: dataHora ?? this.dataHora,
    categoriaPadrao: categoriaPadrao.present
        ? categoriaPadrao.value
        : this.categoriaPadrao,
    categoriaId: categoriaId.present ? categoriaId.value : this.categoriaId,
    descricao: descricao.present ? descricao.value : this.descricao,
    valorCentavos: valorCentavos ?? this.valorCentavos,
    formaPagamento: formaPagamento.present
        ? formaPagamento.value
        : this.formaPagamento,
    estabelecimento: estabelecimento.present
        ? estabelecimento.value
        : this.estabelecimento,
    observacao: observacao.present ? observacao.value : this.observacao,
  );
  DespesaLinha copyWithCompanion(DespesasCompanion data) {
    return DespesaLinha(
      id: data.id.present ? data.id.value : this.id,
      issuer: data.issuer.present ? data.issuer.value : this.issuer,
      subject: data.subject.present ? data.subject.value : this.subject,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      atualizadoEm: data.atualizadoEm.present
          ? data.atualizadoEm.value
          : this.atualizadoEm,
      excluidoEm: data.excluidoEm.present
          ? data.excluidoEm.value
          : this.excluidoEm,
      veiculoId: data.veiculoId.present ? data.veiculoId.value : this.veiculoId,
      dataHora: data.dataHora.present ? data.dataHora.value : this.dataHora,
      categoriaPadrao: data.categoriaPadrao.present
          ? data.categoriaPadrao.value
          : this.categoriaPadrao,
      categoriaId: data.categoriaId.present
          ? data.categoriaId.value
          : this.categoriaId,
      descricao: data.descricao.present ? data.descricao.value : this.descricao,
      valorCentavos: data.valorCentavos.present
          ? data.valorCentavos.value
          : this.valorCentavos,
      formaPagamento: data.formaPagamento.present
          ? data.formaPagamento.value
          : this.formaPagamento,
      estabelecimento: data.estabelecimento.present
          ? data.estabelecimento.value
          : this.estabelecimento,
      observacao: data.observacao.present
          ? data.observacao.value
          : this.observacao,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DespesaLinha(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('dataHora: $dataHora, ')
          ..write('categoriaPadrao: $categoriaPadrao, ')
          ..write('categoriaId: $categoriaId, ')
          ..write('descricao: $descricao, ')
          ..write('valorCentavos: $valorCentavos, ')
          ..write('formaPagamento: $formaPagamento, ')
          ..write('estabelecimento: $estabelecimento, ')
          ..write('observacao: $observacao')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    dataHora,
    categoriaPadrao,
    categoriaId,
    descricao,
    valorCentavos,
    formaPagamento,
    estabelecimento,
    observacao,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DespesaLinha &&
          other.id == this.id &&
          other.issuer == this.issuer &&
          other.subject == this.subject &&
          other.criadoEm == this.criadoEm &&
          other.atualizadoEm == this.atualizadoEm &&
          other.excluidoEm == this.excluidoEm &&
          other.veiculoId == this.veiculoId &&
          other.dataHora == this.dataHora &&
          other.categoriaPadrao == this.categoriaPadrao &&
          other.categoriaId == this.categoriaId &&
          other.descricao == this.descricao &&
          other.valorCentavos == this.valorCentavos &&
          other.formaPagamento == this.formaPagamento &&
          other.estabelecimento == this.estabelecimento &&
          other.observacao == this.observacao);
}

class DespesasCompanion extends UpdateCompanion<DespesaLinha> {
  final Value<String> id;
  final Value<String?> issuer;
  final Value<String?> subject;
  final Value<DateTime> criadoEm;
  final Value<DateTime> atualizadoEm;
  final Value<DateTime?> excluidoEm;
  final Value<String> veiculoId;
  final Value<DateTime> dataHora;
  final Value<String?> categoriaPadrao;
  final Value<String?> categoriaId;
  final Value<String?> descricao;
  final Value<int> valorCentavos;
  final Value<String?> formaPagamento;
  final Value<String?> estabelecimento;
  final Value<String?> observacao;
  final Value<int> rowid;
  const DespesasCompanion({
    this.id = const Value.absent(),
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    this.veiculoId = const Value.absent(),
    this.dataHora = const Value.absent(),
    this.categoriaPadrao = const Value.absent(),
    this.categoriaId = const Value.absent(),
    this.descricao = const Value.absent(),
    this.valorCentavos = const Value.absent(),
    this.formaPagamento = const Value.absent(),
    this.estabelecimento = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DespesasCompanion.insert({
    required String id,
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    required String veiculoId,
    required DateTime dataHora,
    this.categoriaPadrao = const Value.absent(),
    this.categoriaId = const Value.absent(),
    this.descricao = const Value.absent(),
    required int valorCentavos,
    this.formaPagamento = const Value.absent(),
    this.estabelecimento = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       veiculoId = Value(veiculoId),
       dataHora = Value(dataHora),
       valorCentavos = Value(valorCentavos);
  static Insertable<DespesaLinha> custom({
    Expression<String>? id,
    Expression<String>? issuer,
    Expression<String>? subject,
    Expression<DateTime>? criadoEm,
    Expression<DateTime>? atualizadoEm,
    Expression<DateTime>? excluidoEm,
    Expression<String>? veiculoId,
    Expression<DateTime>? dataHora,
    Expression<String>? categoriaPadrao,
    Expression<String>? categoriaId,
    Expression<String>? descricao,
    Expression<int>? valorCentavos,
    Expression<String>? formaPagamento,
    Expression<String>? estabelecimento,
    Expression<String>? observacao,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (issuer != null) 'issuer': issuer,
      if (subject != null) 'subject': subject,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (atualizadoEm != null) 'atualizado_em': atualizadoEm,
      if (excluidoEm != null) 'excluido_em': excluidoEm,
      if (veiculoId != null) 'veiculo_id': veiculoId,
      if (dataHora != null) 'data_hora': dataHora,
      if (categoriaPadrao != null) 'categoria_padrao': categoriaPadrao,
      if (categoriaId != null) 'categoria_id': categoriaId,
      if (descricao != null) 'descricao': descricao,
      if (valorCentavos != null) 'valor_centavos': valorCentavos,
      if (formaPagamento != null) 'forma_pagamento': formaPagamento,
      if (estabelecimento != null) 'estabelecimento': estabelecimento,
      if (observacao != null) 'observacao': observacao,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DespesasCompanion copyWith({
    Value<String>? id,
    Value<String?>? issuer,
    Value<String?>? subject,
    Value<DateTime>? criadoEm,
    Value<DateTime>? atualizadoEm,
    Value<DateTime?>? excluidoEm,
    Value<String>? veiculoId,
    Value<DateTime>? dataHora,
    Value<String?>? categoriaPadrao,
    Value<String?>? categoriaId,
    Value<String?>? descricao,
    Value<int>? valorCentavos,
    Value<String?>? formaPagamento,
    Value<String?>? estabelecimento,
    Value<String?>? observacao,
    Value<int>? rowid,
  }) {
    return DespesasCompanion(
      id: id ?? this.id,
      issuer: issuer ?? this.issuer,
      subject: subject ?? this.subject,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      excluidoEm: excluidoEm ?? this.excluidoEm,
      veiculoId: veiculoId ?? this.veiculoId,
      dataHora: dataHora ?? this.dataHora,
      categoriaPadrao: categoriaPadrao ?? this.categoriaPadrao,
      categoriaId: categoriaId ?? this.categoriaId,
      descricao: descricao ?? this.descricao,
      valorCentavos: valorCentavos ?? this.valorCentavos,
      formaPagamento: formaPagamento ?? this.formaPagamento,
      estabelecimento: estabelecimento ?? this.estabelecimento,
      observacao: observacao ?? this.observacao,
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
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (atualizadoEm.present) {
      map['atualizado_em'] = Variable<DateTime>(atualizadoEm.value);
    }
    if (excluidoEm.present) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm.value);
    }
    if (veiculoId.present) {
      map['veiculo_id'] = Variable<String>(veiculoId.value);
    }
    if (dataHora.present) {
      map['data_hora'] = Variable<DateTime>(dataHora.value);
    }
    if (categoriaPadrao.present) {
      map['categoria_padrao'] = Variable<String>(categoriaPadrao.value);
    }
    if (categoriaId.present) {
      map['categoria_id'] = Variable<String>(categoriaId.value);
    }
    if (descricao.present) {
      map['descricao'] = Variable<String>(descricao.value);
    }
    if (valorCentavos.present) {
      map['valor_centavos'] = Variable<int>(valorCentavos.value);
    }
    if (formaPagamento.present) {
      map['forma_pagamento'] = Variable<String>(formaPagamento.value);
    }
    if (estabelecimento.present) {
      map['estabelecimento'] = Variable<String>(estabelecimento.value);
    }
    if (observacao.present) {
      map['observacao'] = Variable<String>(observacao.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DespesasCompanion(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('dataHora: $dataHora, ')
          ..write('categoriaPadrao: $categoriaPadrao, ')
          ..write('categoriaId: $categoriaId, ')
          ..write('descricao: $descricao, ')
          ..write('valorCentavos: $valorCentavos, ')
          ..write('formaPagamento: $formaPagamento, ')
          ..write('estabelecimento: $estabelecimento, ')
          ..write('observacao: $observacao, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReceitasTable extends Receitas
    with TableInfo<$ReceitasTable, ReceitaLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReceitasTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _excluidoEmMeta = const VerificationMeta(
    'excluidoEm',
  );
  @override
  late final GeneratedColumn<DateTime> excluidoEm = GeneratedColumn<DateTime>(
    'excluido_em',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _veiculoIdMeta = const VerificationMeta(
    'veiculoId',
  );
  @override
  late final GeneratedColumn<String> veiculoId = GeneratedColumn<String>(
    'veiculo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataHoraMeta = const VerificationMeta(
    'dataHora',
  );
  @override
  late final GeneratedColumn<DateTime> dataHora = GeneratedColumn<DateTime>(
    'data_hora',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoriaPadraoMeta = const VerificationMeta(
    'categoriaPadrao',
  );
  @override
  late final GeneratedColumn<String> categoriaPadrao = GeneratedColumn<String>(
    'categoria_padrao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoriaIdMeta = const VerificationMeta(
    'categoriaId',
  );
  @override
  late final GeneratedColumn<String> categoriaId = GeneratedColumn<String>(
    'categoria_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descricaoMeta = const VerificationMeta(
    'descricao',
  );
  @override
  late final GeneratedColumn<String> descricao = GeneratedColumn<String>(
    'descricao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _valorCentavosMeta = const VerificationMeta(
    'valorCentavos',
  );
  @override
  late final GeneratedColumn<int> valorCentavos = GeneratedColumn<int>(
    'valor_centavos',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formaRecebimentoMeta = const VerificationMeta(
    'formaRecebimento',
  );
  @override
  late final GeneratedColumn<String> formaRecebimento = GeneratedColumn<String>(
    'forma_recebimento',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _origemMeta = const VerificationMeta('origem');
  @override
  late final GeneratedColumn<String> origem = GeneratedColumn<String>(
    'origem',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _observacaoMeta = const VerificationMeta(
    'observacao',
  );
  @override
  late final GeneratedColumn<String> observacao = GeneratedColumn<String>(
    'observacao',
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
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    dataHora,
    categoriaPadrao,
    categoriaId,
    descricao,
    valorCentavos,
    formaRecebimento,
    origem,
    observacao,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'receitas';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReceitaLinha> instance, {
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
    if (data.containsKey('excluido_em')) {
      context.handle(
        _excluidoEmMeta,
        excluidoEm.isAcceptableOrUnknown(data['excluido_em']!, _excluidoEmMeta),
      );
    }
    if (data.containsKey('veiculo_id')) {
      context.handle(
        _veiculoIdMeta,
        veiculoId.isAcceptableOrUnknown(data['veiculo_id']!, _veiculoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_veiculoIdMeta);
    }
    if (data.containsKey('data_hora')) {
      context.handle(
        _dataHoraMeta,
        dataHora.isAcceptableOrUnknown(data['data_hora']!, _dataHoraMeta),
      );
    } else if (isInserting) {
      context.missing(_dataHoraMeta);
    }
    if (data.containsKey('categoria_padrao')) {
      context.handle(
        _categoriaPadraoMeta,
        categoriaPadrao.isAcceptableOrUnknown(
          data['categoria_padrao']!,
          _categoriaPadraoMeta,
        ),
      );
    }
    if (data.containsKey('categoria_id')) {
      context.handle(
        _categoriaIdMeta,
        categoriaId.isAcceptableOrUnknown(
          data['categoria_id']!,
          _categoriaIdMeta,
        ),
      );
    }
    if (data.containsKey('descricao')) {
      context.handle(
        _descricaoMeta,
        descricao.isAcceptableOrUnknown(data['descricao']!, _descricaoMeta),
      );
    }
    if (data.containsKey('valor_centavos')) {
      context.handle(
        _valorCentavosMeta,
        valorCentavos.isAcceptableOrUnknown(
          data['valor_centavos']!,
          _valorCentavosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_valorCentavosMeta);
    }
    if (data.containsKey('forma_recebimento')) {
      context.handle(
        _formaRecebimentoMeta,
        formaRecebimento.isAcceptableOrUnknown(
          data['forma_recebimento']!,
          _formaRecebimentoMeta,
        ),
      );
    }
    if (data.containsKey('origem')) {
      context.handle(
        _origemMeta,
        origem.isAcceptableOrUnknown(data['origem']!, _origemMeta),
      );
    }
    if (data.containsKey('observacao')) {
      context.handle(
        _observacaoMeta,
        observacao.isAcceptableOrUnknown(data['observacao']!, _observacaoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReceitaLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReceitaLinha(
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
      criadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}criado_em'],
      )!,
      atualizadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}atualizado_em'],
      )!,
      excluidoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}excluido_em'],
      ),
      veiculoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}veiculo_id'],
      )!,
      dataHora: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data_hora'],
      )!,
      categoriaPadrao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoria_padrao'],
      ),
      categoriaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoria_id'],
      ),
      descricao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descricao'],
      ),
      valorCentavos: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valor_centavos'],
      )!,
      formaRecebimento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}forma_recebimento'],
      ),
      origem: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origem'],
      ),
      observacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao'],
      ),
    );
  }

  @override
  $ReceitasTable createAlias(String alias) {
    return $ReceitasTable(attachedDatabase, alias);
  }
}

class ReceitaLinha extends DataClass implements Insertable<ReceitaLinha> {
  final String id;
  final String? issuer;
  final String? subject;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final DateTime? excluidoEm;
  final String veiculoId;
  final DateTime dataHora;
  final String? categoriaPadrao;
  final String? categoriaId;
  final String? descricao;
  final int valorCentavos;
  final String? formaRecebimento;

  /// Quem pagou (cliente/origem).
  final String? origem;
  final String? observacao;
  const ReceitaLinha({
    required this.id,
    this.issuer,
    this.subject,
    required this.criadoEm,
    required this.atualizadoEm,
    this.excluidoEm,
    required this.veiculoId,
    required this.dataHora,
    this.categoriaPadrao,
    this.categoriaId,
    this.descricao,
    required this.valorCentavos,
    this.formaRecebimento,
    this.origem,
    this.observacao,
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
    map['criado_em'] = Variable<DateTime>(criadoEm);
    map['atualizado_em'] = Variable<DateTime>(atualizadoEm);
    if (!nullToAbsent || excluidoEm != null) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm);
    }
    map['veiculo_id'] = Variable<String>(veiculoId);
    map['data_hora'] = Variable<DateTime>(dataHora);
    if (!nullToAbsent || categoriaPadrao != null) {
      map['categoria_padrao'] = Variable<String>(categoriaPadrao);
    }
    if (!nullToAbsent || categoriaId != null) {
      map['categoria_id'] = Variable<String>(categoriaId);
    }
    if (!nullToAbsent || descricao != null) {
      map['descricao'] = Variable<String>(descricao);
    }
    map['valor_centavos'] = Variable<int>(valorCentavos);
    if (!nullToAbsent || formaRecebimento != null) {
      map['forma_recebimento'] = Variable<String>(formaRecebimento);
    }
    if (!nullToAbsent || origem != null) {
      map['origem'] = Variable<String>(origem);
    }
    if (!nullToAbsent || observacao != null) {
      map['observacao'] = Variable<String>(observacao);
    }
    return map;
  }

  ReceitasCompanion toCompanion(bool nullToAbsent) {
    return ReceitasCompanion(
      id: Value(id),
      issuer: issuer == null && nullToAbsent
          ? const Value.absent()
          : Value(issuer),
      subject: subject == null && nullToAbsent
          ? const Value.absent()
          : Value(subject),
      criadoEm: Value(criadoEm),
      atualizadoEm: Value(atualizadoEm),
      excluidoEm: excluidoEm == null && nullToAbsent
          ? const Value.absent()
          : Value(excluidoEm),
      veiculoId: Value(veiculoId),
      dataHora: Value(dataHora),
      categoriaPadrao: categoriaPadrao == null && nullToAbsent
          ? const Value.absent()
          : Value(categoriaPadrao),
      categoriaId: categoriaId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoriaId),
      descricao: descricao == null && nullToAbsent
          ? const Value.absent()
          : Value(descricao),
      valorCentavos: Value(valorCentavos),
      formaRecebimento: formaRecebimento == null && nullToAbsent
          ? const Value.absent()
          : Value(formaRecebimento),
      origem: origem == null && nullToAbsent
          ? const Value.absent()
          : Value(origem),
      observacao: observacao == null && nullToAbsent
          ? const Value.absent()
          : Value(observacao),
    );
  }

  factory ReceitaLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReceitaLinha(
      id: serializer.fromJson<String>(json['id']),
      issuer: serializer.fromJson<String?>(json['issuer']),
      subject: serializer.fromJson<String?>(json['subject']),
      criadoEm: serializer.fromJson<DateTime>(json['criadoEm']),
      atualizadoEm: serializer.fromJson<DateTime>(json['atualizadoEm']),
      excluidoEm: serializer.fromJson<DateTime?>(json['excluidoEm']),
      veiculoId: serializer.fromJson<String>(json['veiculoId']),
      dataHora: serializer.fromJson<DateTime>(json['dataHora']),
      categoriaPadrao: serializer.fromJson<String?>(json['categoriaPadrao']),
      categoriaId: serializer.fromJson<String?>(json['categoriaId']),
      descricao: serializer.fromJson<String?>(json['descricao']),
      valorCentavos: serializer.fromJson<int>(json['valorCentavos']),
      formaRecebimento: serializer.fromJson<String?>(json['formaRecebimento']),
      origem: serializer.fromJson<String?>(json['origem']),
      observacao: serializer.fromJson<String?>(json['observacao']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'issuer': serializer.toJson<String?>(issuer),
      'subject': serializer.toJson<String?>(subject),
      'criadoEm': serializer.toJson<DateTime>(criadoEm),
      'atualizadoEm': serializer.toJson<DateTime>(atualizadoEm),
      'excluidoEm': serializer.toJson<DateTime?>(excluidoEm),
      'veiculoId': serializer.toJson<String>(veiculoId),
      'dataHora': serializer.toJson<DateTime>(dataHora),
      'categoriaPadrao': serializer.toJson<String?>(categoriaPadrao),
      'categoriaId': serializer.toJson<String?>(categoriaId),
      'descricao': serializer.toJson<String?>(descricao),
      'valorCentavos': serializer.toJson<int>(valorCentavos),
      'formaRecebimento': serializer.toJson<String?>(formaRecebimento),
      'origem': serializer.toJson<String?>(origem),
      'observacao': serializer.toJson<String?>(observacao),
    };
  }

  ReceitaLinha copyWith({
    String? id,
    Value<String?> issuer = const Value.absent(),
    Value<String?> subject = const Value.absent(),
    DateTime? criadoEm,
    DateTime? atualizadoEm,
    Value<DateTime?> excluidoEm = const Value.absent(),
    String? veiculoId,
    DateTime? dataHora,
    Value<String?> categoriaPadrao = const Value.absent(),
    Value<String?> categoriaId = const Value.absent(),
    Value<String?> descricao = const Value.absent(),
    int? valorCentavos,
    Value<String?> formaRecebimento = const Value.absent(),
    Value<String?> origem = const Value.absent(),
    Value<String?> observacao = const Value.absent(),
  }) => ReceitaLinha(
    id: id ?? this.id,
    issuer: issuer.present ? issuer.value : this.issuer,
    subject: subject.present ? subject.value : this.subject,
    criadoEm: criadoEm ?? this.criadoEm,
    atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    excluidoEm: excluidoEm.present ? excluidoEm.value : this.excluidoEm,
    veiculoId: veiculoId ?? this.veiculoId,
    dataHora: dataHora ?? this.dataHora,
    categoriaPadrao: categoriaPadrao.present
        ? categoriaPadrao.value
        : this.categoriaPadrao,
    categoriaId: categoriaId.present ? categoriaId.value : this.categoriaId,
    descricao: descricao.present ? descricao.value : this.descricao,
    valorCentavos: valorCentavos ?? this.valorCentavos,
    formaRecebimento: formaRecebimento.present
        ? formaRecebimento.value
        : this.formaRecebimento,
    origem: origem.present ? origem.value : this.origem,
    observacao: observacao.present ? observacao.value : this.observacao,
  );
  ReceitaLinha copyWithCompanion(ReceitasCompanion data) {
    return ReceitaLinha(
      id: data.id.present ? data.id.value : this.id,
      issuer: data.issuer.present ? data.issuer.value : this.issuer,
      subject: data.subject.present ? data.subject.value : this.subject,
      criadoEm: data.criadoEm.present ? data.criadoEm.value : this.criadoEm,
      atualizadoEm: data.atualizadoEm.present
          ? data.atualizadoEm.value
          : this.atualizadoEm,
      excluidoEm: data.excluidoEm.present
          ? data.excluidoEm.value
          : this.excluidoEm,
      veiculoId: data.veiculoId.present ? data.veiculoId.value : this.veiculoId,
      dataHora: data.dataHora.present ? data.dataHora.value : this.dataHora,
      categoriaPadrao: data.categoriaPadrao.present
          ? data.categoriaPadrao.value
          : this.categoriaPadrao,
      categoriaId: data.categoriaId.present
          ? data.categoriaId.value
          : this.categoriaId,
      descricao: data.descricao.present ? data.descricao.value : this.descricao,
      valorCentavos: data.valorCentavos.present
          ? data.valorCentavos.value
          : this.valorCentavos,
      formaRecebimento: data.formaRecebimento.present
          ? data.formaRecebimento.value
          : this.formaRecebimento,
      origem: data.origem.present ? data.origem.value : this.origem,
      observacao: data.observacao.present
          ? data.observacao.value
          : this.observacao,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReceitaLinha(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('dataHora: $dataHora, ')
          ..write('categoriaPadrao: $categoriaPadrao, ')
          ..write('categoriaId: $categoriaId, ')
          ..write('descricao: $descricao, ')
          ..write('valorCentavos: $valorCentavos, ')
          ..write('formaRecebimento: $formaRecebimento, ')
          ..write('origem: $origem, ')
          ..write('observacao: $observacao')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    issuer,
    subject,
    criadoEm,
    atualizadoEm,
    excluidoEm,
    veiculoId,
    dataHora,
    categoriaPadrao,
    categoriaId,
    descricao,
    valorCentavos,
    formaRecebimento,
    origem,
    observacao,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReceitaLinha &&
          other.id == this.id &&
          other.issuer == this.issuer &&
          other.subject == this.subject &&
          other.criadoEm == this.criadoEm &&
          other.atualizadoEm == this.atualizadoEm &&
          other.excluidoEm == this.excluidoEm &&
          other.veiculoId == this.veiculoId &&
          other.dataHora == this.dataHora &&
          other.categoriaPadrao == this.categoriaPadrao &&
          other.categoriaId == this.categoriaId &&
          other.descricao == this.descricao &&
          other.valorCentavos == this.valorCentavos &&
          other.formaRecebimento == this.formaRecebimento &&
          other.origem == this.origem &&
          other.observacao == this.observacao);
}

class ReceitasCompanion extends UpdateCompanion<ReceitaLinha> {
  final Value<String> id;
  final Value<String?> issuer;
  final Value<String?> subject;
  final Value<DateTime> criadoEm;
  final Value<DateTime> atualizadoEm;
  final Value<DateTime?> excluidoEm;
  final Value<String> veiculoId;
  final Value<DateTime> dataHora;
  final Value<String?> categoriaPadrao;
  final Value<String?> categoriaId;
  final Value<String?> descricao;
  final Value<int> valorCentavos;
  final Value<String?> formaRecebimento;
  final Value<String?> origem;
  final Value<String?> observacao;
  final Value<int> rowid;
  const ReceitasCompanion({
    this.id = const Value.absent(),
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    this.veiculoId = const Value.absent(),
    this.dataHora = const Value.absent(),
    this.categoriaPadrao = const Value.absent(),
    this.categoriaId = const Value.absent(),
    this.descricao = const Value.absent(),
    this.valorCentavos = const Value.absent(),
    this.formaRecebimento = const Value.absent(),
    this.origem = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReceitasCompanion.insert({
    required String id,
    this.issuer = const Value.absent(),
    this.subject = const Value.absent(),
    this.criadoEm = const Value.absent(),
    this.atualizadoEm = const Value.absent(),
    this.excluidoEm = const Value.absent(),
    required String veiculoId,
    required DateTime dataHora,
    this.categoriaPadrao = const Value.absent(),
    this.categoriaId = const Value.absent(),
    this.descricao = const Value.absent(),
    required int valorCentavos,
    this.formaRecebimento = const Value.absent(),
    this.origem = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       veiculoId = Value(veiculoId),
       dataHora = Value(dataHora),
       valorCentavos = Value(valorCentavos);
  static Insertable<ReceitaLinha> custom({
    Expression<String>? id,
    Expression<String>? issuer,
    Expression<String>? subject,
    Expression<DateTime>? criadoEm,
    Expression<DateTime>? atualizadoEm,
    Expression<DateTime>? excluidoEm,
    Expression<String>? veiculoId,
    Expression<DateTime>? dataHora,
    Expression<String>? categoriaPadrao,
    Expression<String>? categoriaId,
    Expression<String>? descricao,
    Expression<int>? valorCentavos,
    Expression<String>? formaRecebimento,
    Expression<String>? origem,
    Expression<String>? observacao,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (issuer != null) 'issuer': issuer,
      if (subject != null) 'subject': subject,
      if (criadoEm != null) 'criado_em': criadoEm,
      if (atualizadoEm != null) 'atualizado_em': atualizadoEm,
      if (excluidoEm != null) 'excluido_em': excluidoEm,
      if (veiculoId != null) 'veiculo_id': veiculoId,
      if (dataHora != null) 'data_hora': dataHora,
      if (categoriaPadrao != null) 'categoria_padrao': categoriaPadrao,
      if (categoriaId != null) 'categoria_id': categoriaId,
      if (descricao != null) 'descricao': descricao,
      if (valorCentavos != null) 'valor_centavos': valorCentavos,
      if (formaRecebimento != null) 'forma_recebimento': formaRecebimento,
      if (origem != null) 'origem': origem,
      if (observacao != null) 'observacao': observacao,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReceitasCompanion copyWith({
    Value<String>? id,
    Value<String?>? issuer,
    Value<String?>? subject,
    Value<DateTime>? criadoEm,
    Value<DateTime>? atualizadoEm,
    Value<DateTime?>? excluidoEm,
    Value<String>? veiculoId,
    Value<DateTime>? dataHora,
    Value<String?>? categoriaPadrao,
    Value<String?>? categoriaId,
    Value<String?>? descricao,
    Value<int>? valorCentavos,
    Value<String?>? formaRecebimento,
    Value<String?>? origem,
    Value<String?>? observacao,
    Value<int>? rowid,
  }) {
    return ReceitasCompanion(
      id: id ?? this.id,
      issuer: issuer ?? this.issuer,
      subject: subject ?? this.subject,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      excluidoEm: excluidoEm ?? this.excluidoEm,
      veiculoId: veiculoId ?? this.veiculoId,
      dataHora: dataHora ?? this.dataHora,
      categoriaPadrao: categoriaPadrao ?? this.categoriaPadrao,
      categoriaId: categoriaId ?? this.categoriaId,
      descricao: descricao ?? this.descricao,
      valorCentavos: valorCentavos ?? this.valorCentavos,
      formaRecebimento: formaRecebimento ?? this.formaRecebimento,
      origem: origem ?? this.origem,
      observacao: observacao ?? this.observacao,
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
    if (criadoEm.present) {
      map['criado_em'] = Variable<DateTime>(criadoEm.value);
    }
    if (atualizadoEm.present) {
      map['atualizado_em'] = Variable<DateTime>(atualizadoEm.value);
    }
    if (excluidoEm.present) {
      map['excluido_em'] = Variable<DateTime>(excluidoEm.value);
    }
    if (veiculoId.present) {
      map['veiculo_id'] = Variable<String>(veiculoId.value);
    }
    if (dataHora.present) {
      map['data_hora'] = Variable<DateTime>(dataHora.value);
    }
    if (categoriaPadrao.present) {
      map['categoria_padrao'] = Variable<String>(categoriaPadrao.value);
    }
    if (categoriaId.present) {
      map['categoria_id'] = Variable<String>(categoriaId.value);
    }
    if (descricao.present) {
      map['descricao'] = Variable<String>(descricao.value);
    }
    if (valorCentavos.present) {
      map['valor_centavos'] = Variable<int>(valorCentavos.value);
    }
    if (formaRecebimento.present) {
      map['forma_recebimento'] = Variable<String>(formaRecebimento.value);
    }
    if (origem.present) {
      map['origem'] = Variable<String>(origem.value);
    }
    if (observacao.present) {
      map['observacao'] = Variable<String>(observacao.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReceitasCompanion(')
          ..write('id: $id, ')
          ..write('issuer: $issuer, ')
          ..write('subject: $subject, ')
          ..write('criadoEm: $criadoEm, ')
          ..write('atualizadoEm: $atualizadoEm, ')
          ..write('excluidoEm: $excluidoEm, ')
          ..write('veiculoId: $veiculoId, ')
          ..write('dataHora: $dataHora, ')
          ..write('categoriaPadrao: $categoriaPadrao, ')
          ..write('categoriaId: $categoriaId, ')
          ..write('descricao: $descricao, ')
          ..write('valorCentavos: $valorCentavos, ')
          ..write('formaRecebimento: $formaRecebimento, ')
          ..write('origem: $origem, ')
          ..write('observacao: $observacao, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$BancoLocal extends GeneratedDatabase {
  _$BancoLocal(QueryExecutor e) : super(e);
  $BancoLocalManager get managers => $BancoLocalManager(this);
  late final $VeiculosTable veiculos = $VeiculosTable(this);
  late final $VeiculoCombustiveisTable veiculoCombustiveis =
      $VeiculoCombustiveisTable(this);
  late final $LeiturasOdometroTable leiturasOdometro = $LeiturasOdometroTable(
    this,
  );
  late final $AbastecimentosTable abastecimentos = $AbastecimentosTable(this);
  late final $PostosTable postos = $PostosTable(this);
  late final $ManutencoesTable manutencoes = $ManutencoesTable(this);
  late final $LembretesTable lembretes = $LembretesTable(this);
  late final $NotificacoesLembretesTable notificacoesLembretes =
      $NotificacoesLembretesTable(this);
  late final $EstadoNotificacoesEscopoTable estadoNotificacoesEscopo =
      $EstadoNotificacoesEscopoTable(this);
  late final $CategoriasFinanceirasTable categoriasFinanceiras =
      $CategoriasFinanceirasTable(this);
  late final $DespesasTable despesas = $DespesasTable(this);
  late final $ReceitasTable receitas = $ReceitasTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    veiculos,
    veiculoCombustiveis,
    leiturasOdometro,
    abastecimentos,
    postos,
    manutencoes,
    lembretes,
    notificacoesLembretes,
    estadoNotificacoesEscopo,
    categoriasFinanceiras,
    despesas,
    receitas,
  ];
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
  Value<String?> tipo,
  Value<int?> capacidadeTanqueMl,
  Value<int?> capacidadeGnvMilesimosM3,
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
  Value<String?> tipo,
  Value<int?> capacidadeTanqueMl,
  Value<int?> capacidadeGnvMilesimosM3,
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

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capacidadeTanqueMl => $composableBuilder(
    column: $table.capacidadeTanqueMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capacidadeGnvMilesimosM3 => $composableBuilder(
    column: $table.capacidadeGnvMilesimosM3,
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

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capacidadeTanqueMl => $composableBuilder(
    column: $table.capacidadeTanqueMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capacidadeGnvMilesimosM3 => $composableBuilder(
    column: $table.capacidadeGnvMilesimosM3,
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

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<int> get capacidadeTanqueMl => $composableBuilder(
    column: $table.capacidadeTanqueMl,
    builder: (column) => column,
  );

  GeneratedColumn<int> get capacidadeGnvMilesimosM3 => $composableBuilder(
    column: $table.capacidadeGnvMilesimosM3,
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
                Value<String?> tipo = const Value.absent(),
                Value<int?> capacidadeTanqueMl = const Value.absent(),
                Value<int?> capacidadeGnvMilesimosM3 = const Value.absent(),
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
                tipo: tipo,
                capacidadeTanqueMl: capacidadeTanqueMl,
                capacidadeGnvMilesimosM3: capacidadeGnvMilesimosM3,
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
                Value<String?> tipo = const Value.absent(),
                Value<int?> capacidadeTanqueMl = const Value.absent(),
                Value<int?> capacidadeGnvMilesimosM3 = const Value.absent(),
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
                tipo: tipo,
                capacidadeTanqueMl: capacidadeTanqueMl,
                capacidadeGnvMilesimosM3: capacidadeGnvMilesimosM3,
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
typedef $$VeiculoCombustiveisTableCreateCompanionBuilder =
    VeiculoCombustiveisCompanion Function({
      required String id,
      Value<String?> issuer,
      Value<String?> subject,
      Value<DateTime> criadoEm,
      Value<DateTime> atualizadoEm,
      Value<DateTime?> excluidoEm,
      required String veiculoId,
      required String combustivel,
      Value<int> rowid,
    });
typedef $$VeiculoCombustiveisTableUpdateCompanionBuilder =
    VeiculoCombustiveisCompanion Function({
      Value<String> id,
      Value<String?> issuer,
      Value<String?> subject,
      Value<DateTime> criadoEm,
      Value<DateTime> atualizadoEm,
      Value<DateTime?> excluidoEm,
      Value<String> veiculoId,
      Value<String> combustivel,
      Value<int> rowid,
    });

class $$VeiculoCombustiveisTableFilterComposer
    extends Composer<_$BancoLocal, $VeiculoCombustiveisTable> {
  $$VeiculoCombustiveisTableFilterComposer({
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

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get combustivel => $composableBuilder(
    column: $table.combustivel,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VeiculoCombustiveisTableOrderingComposer
    extends Composer<_$BancoLocal, $VeiculoCombustiveisTable> {
  $$VeiculoCombustiveisTableOrderingComposer({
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

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get combustivel => $composableBuilder(
    column: $table.combustivel,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VeiculoCombustiveisTableAnnotationComposer
    extends Composer<_$BancoLocal, $VeiculoCombustiveisTable> {
  $$VeiculoCombustiveisTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get veiculoId =>
      $composableBuilder(column: $table.veiculoId, builder: (column) => column);

  GeneratedColumn<String> get combustivel => $composableBuilder(
    column: $table.combustivel,
    builder: (column) => column,
  );
}

class $$VeiculoCombustiveisTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $VeiculoCombustiveisTable,
          CombustivelLinha,
          $$VeiculoCombustiveisTableFilterComposer,
          $$VeiculoCombustiveisTableOrderingComposer,
          $$VeiculoCombustiveisTableAnnotationComposer,
          $$VeiculoCombustiveisTableCreateCompanionBuilder,
          $$VeiculoCombustiveisTableUpdateCompanionBuilder,
          (
            CombustivelLinha,
            BaseReferences<
              _$BancoLocal,
              $VeiculoCombustiveisTable,
              CombustivelLinha
            >,
          ),
          CombustivelLinha,
          PrefetchHooks Function()
        > {
  $$VeiculoCombustiveisTableTableManager(
    _$BancoLocal db,
    $VeiculoCombustiveisTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VeiculoCombustiveisTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VeiculoCombustiveisTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$VeiculoCombustiveisTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                Value<String> veiculoId = const Value.absent(),
                Value<String> combustivel = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VeiculoCombustiveisCompanion(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                combustivel: combustivel,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                required String veiculoId,
                required String combustivel,
                Value<int> rowid = const Value.absent(),
              }) => VeiculoCombustiveisCompanion.insert(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                combustivel: combustivel,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VeiculoCombustiveisTable, CombustivelLinha>(
                    table,
                  ),
                  BaseReferences<
                    _$BancoLocal,
                    $VeiculoCombustiveisTable,
                    CombustivelLinha
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VeiculoCombustiveisTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $VeiculoCombustiveisTable,
      CombustivelLinha,
      $$VeiculoCombustiveisTableFilterComposer,
      $$VeiculoCombustiveisTableOrderingComposer,
      $$VeiculoCombustiveisTableAnnotationComposer,
      $$VeiculoCombustiveisTableCreateCompanionBuilder,
      $$VeiculoCombustiveisTableUpdateCompanionBuilder,
      (
        CombustivelLinha,
        BaseReferences<
          _$BancoLocal,
          $VeiculoCombustiveisTable,
          CombustivelLinha
        >,
      ),
      CombustivelLinha,
      PrefetchHooks Function()
    >;
typedef $$LeiturasOdometroTableCreateCompanionBuilder =
    LeiturasOdometroCompanion Function({
      required String id,
      Value<String?> issuer,
      Value<String?> subject,
      Value<DateTime> criadoEm,
      Value<DateTime> atualizadoEm,
      Value<DateTime?> excluidoEm,
      required String veiculoId,
      required DateTime dataHora,
      required int km,
      required String origem,
      Value<String?> abastecimentoId,
      Value<String?> manutencaoId,
      Value<String?> despesaId,
      Value<String?> motivoCorrecao,
      Value<String?> observacao,
      Value<int> rowid,
    });
typedef $$LeiturasOdometroTableUpdateCompanionBuilder =
    LeiturasOdometroCompanion Function({
      Value<String> id,
      Value<String?> issuer,
      Value<String?> subject,
      Value<DateTime> criadoEm,
      Value<DateTime> atualizadoEm,
      Value<DateTime?> excluidoEm,
      Value<String> veiculoId,
      Value<DateTime> dataHora,
      Value<int> km,
      Value<String> origem,
      Value<String?> abastecimentoId,
      Value<String?> manutencaoId,
      Value<String?> despesaId,
      Value<String?> motivoCorrecao,
      Value<String?> observacao,
      Value<int> rowid,
    });

class $$LeiturasOdometroTableFilterComposer
    extends Composer<_$BancoLocal, $LeiturasOdometroTable> {
  $$LeiturasOdometroTableFilterComposer({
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

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dataHora => $composableBuilder(
    column: $table.dataHora,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get km => $composableBuilder(
    column: $table.km,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origem => $composableBuilder(
    column: $table.origem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get abastecimentoId => $composableBuilder(
    column: $table.abastecimentoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get manutencaoId => $composableBuilder(
    column: $table.manutencaoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get despesaId => $composableBuilder(
    column: $table.despesaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get motivoCorrecao => $composableBuilder(
    column: $table.motivoCorrecao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LeiturasOdometroTableOrderingComposer
    extends Composer<_$BancoLocal, $LeiturasOdometroTable> {
  $$LeiturasOdometroTableOrderingComposer({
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

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dataHora => $composableBuilder(
    column: $table.dataHora,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get km => $composableBuilder(
    column: $table.km,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origem => $composableBuilder(
    column: $table.origem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get abastecimentoId => $composableBuilder(
    column: $table.abastecimentoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get manutencaoId => $composableBuilder(
    column: $table.manutencaoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get despesaId => $composableBuilder(
    column: $table.despesaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get motivoCorrecao => $composableBuilder(
    column: $table.motivoCorrecao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LeiturasOdometroTableAnnotationComposer
    extends Composer<_$BancoLocal, $LeiturasOdometroTable> {
  $$LeiturasOdometroTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get veiculoId =>
      $composableBuilder(column: $table.veiculoId, builder: (column) => column);

  GeneratedColumn<DateTime> get dataHora =>
      $composableBuilder(column: $table.dataHora, builder: (column) => column);

  GeneratedColumn<int> get km =>
      $composableBuilder(column: $table.km, builder: (column) => column);

  GeneratedColumn<String> get origem =>
      $composableBuilder(column: $table.origem, builder: (column) => column);

  GeneratedColumn<String> get abastecimentoId => $composableBuilder(
    column: $table.abastecimentoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get manutencaoId => $composableBuilder(
    column: $table.manutencaoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get despesaId =>
      $composableBuilder(column: $table.despesaId, builder: (column) => column);

  GeneratedColumn<String> get motivoCorrecao => $composableBuilder(
    column: $table.motivoCorrecao,
    builder: (column) => column,
  );

  GeneratedColumn<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => column,
  );
}

class $$LeiturasOdometroTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $LeiturasOdometroTable,
          LeituraLinha,
          $$LeiturasOdometroTableFilterComposer,
          $$LeiturasOdometroTableOrderingComposer,
          $$LeiturasOdometroTableAnnotationComposer,
          $$LeiturasOdometroTableCreateCompanionBuilder,
          $$LeiturasOdometroTableUpdateCompanionBuilder,
          (
            LeituraLinha,
            BaseReferences<_$BancoLocal, $LeiturasOdometroTable, LeituraLinha>,
          ),
          LeituraLinha,
          PrefetchHooks Function()
        > {
  $$LeiturasOdometroTableTableManager(
    _$BancoLocal db,
    $LeiturasOdometroTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LeiturasOdometroTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LeiturasOdometroTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LeiturasOdometroTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                Value<String> veiculoId = const Value.absent(),
                Value<DateTime> dataHora = const Value.absent(),
                Value<int> km = const Value.absent(),
                Value<String> origem = const Value.absent(),
                Value<String?> abastecimentoId = const Value.absent(),
                Value<String?> manutencaoId = const Value.absent(),
                Value<String?> despesaId = const Value.absent(),
                Value<String?> motivoCorrecao = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LeiturasOdometroCompanion(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                dataHora: dataHora,
                km: km,
                origem: origem,
                abastecimentoId: abastecimentoId,
                manutencaoId: manutencaoId,
                despesaId: despesaId,
                motivoCorrecao: motivoCorrecao,
                observacao: observacao,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                required String veiculoId,
                required DateTime dataHora,
                required int km,
                required String origem,
                Value<String?> abastecimentoId = const Value.absent(),
                Value<String?> manutencaoId = const Value.absent(),
                Value<String?> despesaId = const Value.absent(),
                Value<String?> motivoCorrecao = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LeiturasOdometroCompanion.insert(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                dataHora: dataHora,
                km: km,
                origem: origem,
                abastecimentoId: abastecimentoId,
                manutencaoId: manutencaoId,
                despesaId: despesaId,
                motivoCorrecao: motivoCorrecao,
                observacao: observacao,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LeiturasOdometroTable, LeituraLinha>(table),
                  BaseReferences<
                    _$BancoLocal,
                    $LeiturasOdometroTable,
                    LeituraLinha
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LeiturasOdometroTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $LeiturasOdometroTable,
      LeituraLinha,
      $$LeiturasOdometroTableFilterComposer,
      $$LeiturasOdometroTableOrderingComposer,
      $$LeiturasOdometroTableAnnotationComposer,
      $$LeiturasOdometroTableCreateCompanionBuilder,
      $$LeiturasOdometroTableUpdateCompanionBuilder,
      (
        LeituraLinha,
        BaseReferences<_$BancoLocal, $LeiturasOdometroTable, LeituraLinha>,
      ),
      LeituraLinha,
      PrefetchHooks Function()
    >;
typedef $$AbastecimentosTableCreateCompanionBuilder =
    AbastecimentosCompanion Function({
      required String id,
      Value<String?> issuer,
      Value<String?> subject,
      Value<DateTime> criadoEm,
      Value<DateTime> atualizadoEm,
      Value<DateTime?> excluidoEm,
      required String veiculoId,
      required DateTime dataHora,
      required String combustivel,
      required int quantidadeMilesimos,
      required int precoMilesimos,
      required int totalCentavos,
      required bool tanqueCheio,
      Value<bool> esqueceuAnterior,
      Value<String?> postoId,
      Value<String?> observacao,
      Value<int> rowid,
    });
typedef $$AbastecimentosTableUpdateCompanionBuilder =
    AbastecimentosCompanion Function({
      Value<String> id,
      Value<String?> issuer,
      Value<String?> subject,
      Value<DateTime> criadoEm,
      Value<DateTime> atualizadoEm,
      Value<DateTime?> excluidoEm,
      Value<String> veiculoId,
      Value<DateTime> dataHora,
      Value<String> combustivel,
      Value<int> quantidadeMilesimos,
      Value<int> precoMilesimos,
      Value<int> totalCentavos,
      Value<bool> tanqueCheio,
      Value<bool> esqueceuAnterior,
      Value<String?> postoId,
      Value<String?> observacao,
      Value<int> rowid,
    });

class $$AbastecimentosTableFilterComposer
    extends Composer<_$BancoLocal, $AbastecimentosTable> {
  $$AbastecimentosTableFilterComposer({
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

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dataHora => $composableBuilder(
    column: $table.dataHora,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get combustivel => $composableBuilder(
    column: $table.combustivel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantidadeMilesimos => $composableBuilder(
    column: $table.quantidadeMilesimos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get precoMilesimos => $composableBuilder(
    column: $table.precoMilesimos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalCentavos => $composableBuilder(
    column: $table.totalCentavos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get tanqueCheio => $composableBuilder(
    column: $table.tanqueCheio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get esqueceuAnterior => $composableBuilder(
    column: $table.esqueceuAnterior,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get postoId => $composableBuilder(
    column: $table.postoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AbastecimentosTableOrderingComposer
    extends Composer<_$BancoLocal, $AbastecimentosTable> {
  $$AbastecimentosTableOrderingComposer({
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

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dataHora => $composableBuilder(
    column: $table.dataHora,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get combustivel => $composableBuilder(
    column: $table.combustivel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantidadeMilesimos => $composableBuilder(
    column: $table.quantidadeMilesimos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get precoMilesimos => $composableBuilder(
    column: $table.precoMilesimos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalCentavos => $composableBuilder(
    column: $table.totalCentavos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get tanqueCheio => $composableBuilder(
    column: $table.tanqueCheio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get esqueceuAnterior => $composableBuilder(
    column: $table.esqueceuAnterior,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get postoId => $composableBuilder(
    column: $table.postoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AbastecimentosTableAnnotationComposer
    extends Composer<_$BancoLocal, $AbastecimentosTable> {
  $$AbastecimentosTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get veiculoId =>
      $composableBuilder(column: $table.veiculoId, builder: (column) => column);

  GeneratedColumn<DateTime> get dataHora =>
      $composableBuilder(column: $table.dataHora, builder: (column) => column);

  GeneratedColumn<String> get combustivel => $composableBuilder(
    column: $table.combustivel,
    builder: (column) => column,
  );

  GeneratedColumn<int> get quantidadeMilesimos => $composableBuilder(
    column: $table.quantidadeMilesimos,
    builder: (column) => column,
  );

  GeneratedColumn<int> get precoMilesimos => $composableBuilder(
    column: $table.precoMilesimos,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalCentavos => $composableBuilder(
    column: $table.totalCentavos,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get tanqueCheio => $composableBuilder(
    column: $table.tanqueCheio,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get esqueceuAnterior => $composableBuilder(
    column: $table.esqueceuAnterior,
    builder: (column) => column,
  );

  GeneratedColumn<String> get postoId =>
      $composableBuilder(column: $table.postoId, builder: (column) => column);

  GeneratedColumn<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => column,
  );
}

class $$AbastecimentosTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $AbastecimentosTable,
          AbastecimentoLinha,
          $$AbastecimentosTableFilterComposer,
          $$AbastecimentosTableOrderingComposer,
          $$AbastecimentosTableAnnotationComposer,
          $$AbastecimentosTableCreateCompanionBuilder,
          $$AbastecimentosTableUpdateCompanionBuilder,
          (
            AbastecimentoLinha,
            BaseReferences<
              _$BancoLocal,
              $AbastecimentosTable,
              AbastecimentoLinha
            >,
          ),
          AbastecimentoLinha,
          PrefetchHooks Function()
        > {
  $$AbastecimentosTableTableManager(_$BancoLocal db, $AbastecimentosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AbastecimentosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AbastecimentosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AbastecimentosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                Value<String> veiculoId = const Value.absent(),
                Value<DateTime> dataHora = const Value.absent(),
                Value<String> combustivel = const Value.absent(),
                Value<int> quantidadeMilesimos = const Value.absent(),
                Value<int> precoMilesimos = const Value.absent(),
                Value<int> totalCentavos = const Value.absent(),
                Value<bool> tanqueCheio = const Value.absent(),
                Value<bool> esqueceuAnterior = const Value.absent(),
                Value<String?> postoId = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AbastecimentosCompanion(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                dataHora: dataHora,
                combustivel: combustivel,
                quantidadeMilesimos: quantidadeMilesimos,
                precoMilesimos: precoMilesimos,
                totalCentavos: totalCentavos,
                tanqueCheio: tanqueCheio,
                esqueceuAnterior: esqueceuAnterior,
                postoId: postoId,
                observacao: observacao,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                required String veiculoId,
                required DateTime dataHora,
                required String combustivel,
                required int quantidadeMilesimos,
                required int precoMilesimos,
                required int totalCentavos,
                required bool tanqueCheio,
                Value<bool> esqueceuAnterior = const Value.absent(),
                Value<String?> postoId = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AbastecimentosCompanion.insert(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                dataHora: dataHora,
                combustivel: combustivel,
                quantidadeMilesimos: quantidadeMilesimos,
                precoMilesimos: precoMilesimos,
                totalCentavos: totalCentavos,
                tanqueCheio: tanqueCheio,
                esqueceuAnterior: esqueceuAnterior,
                postoId: postoId,
                observacao: observacao,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AbastecimentosTable, AbastecimentoLinha>(table),
                  BaseReferences<
                    _$BancoLocal,
                    $AbastecimentosTable,
                    AbastecimentoLinha
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AbastecimentosTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $AbastecimentosTable,
      AbastecimentoLinha,
      $$AbastecimentosTableFilterComposer,
      $$AbastecimentosTableOrderingComposer,
      $$AbastecimentosTableAnnotationComposer,
      $$AbastecimentosTableCreateCompanionBuilder,
      $$AbastecimentosTableUpdateCompanionBuilder,
      (
        AbastecimentoLinha,
        BaseReferences<_$BancoLocal, $AbastecimentosTable, AbastecimentoLinha>,
      ),
      AbastecimentoLinha,
      PrefetchHooks Function()
    >;
typedef $$PostosTableCreateCompanionBuilder = PostosCompanion Function({
  required String id,
  Value<String?> issuer,
  Value<String?> subject,
  Value<DateTime> criadoEm,
  Value<DateTime> atualizadoEm,
  Value<DateTime?> excluidoEm,
  required String nome,
  Value<String?> bandeira,
  Value<String?> cidade,
  Value<bool> ativo,
  Value<int> rowid,
});
typedef $$PostosTableUpdateCompanionBuilder = PostosCompanion Function({
  Value<String> id,
  Value<String?> issuer,
  Value<String?> subject,
  Value<DateTime> criadoEm,
  Value<DateTime> atualizadoEm,
  Value<DateTime?> excluidoEm,
  Value<String> nome,
  Value<String?> bandeira,
  Value<String?> cidade,
  Value<bool> ativo,
  Value<int> rowid,
});

class $$PostosTableFilterComposer extends Composer<_$BancoLocal, $PostosTable> {
  $$PostosTableFilterComposer({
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

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bandeira => $composableBuilder(
    column: $table.bandeira,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cidade => $composableBuilder(
    column: $table.cidade,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ativo => $composableBuilder(
    column: $table.ativo,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PostosTableOrderingComposer
    extends Composer<_$BancoLocal, $PostosTable> {
  $$PostosTableOrderingComposer({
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

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bandeira => $composableBuilder(
    column: $table.bandeira,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cidade => $composableBuilder(
    column: $table.cidade,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ativo => $composableBuilder(
    column: $table.ativo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PostosTableAnnotationComposer
    extends Composer<_$BancoLocal, $PostosTable> {
  $$PostosTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nome =>
      $composableBuilder(column: $table.nome, builder: (column) => column);

  GeneratedColumn<String> get bandeira =>
      $composableBuilder(column: $table.bandeira, builder: (column) => column);

  GeneratedColumn<String> get cidade =>
      $composableBuilder(column: $table.cidade, builder: (column) => column);

  GeneratedColumn<bool> get ativo =>
      $composableBuilder(column: $table.ativo, builder: (column) => column);
}

class $$PostosTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $PostosTable,
          PostoLinha,
          $$PostosTableFilterComposer,
          $$PostosTableOrderingComposer,
          $$PostosTableAnnotationComposer,
          $$PostosTableCreateCompanionBuilder,
          $$PostosTableUpdateCompanionBuilder,
          (PostoLinha, BaseReferences<_$BancoLocal, $PostosTable, PostoLinha>),
          PostoLinha,
          PrefetchHooks Function()
        > {
  $$PostosTableTableManager(_$BancoLocal db, $PostosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PostosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PostosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PostosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                Value<String> nome = const Value.absent(),
                Value<String?> bandeira = const Value.absent(),
                Value<String?> cidade = const Value.absent(),
                Value<bool> ativo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PostosCompanion(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                nome: nome,
                bandeira: bandeira,
                cidade: cidade,
                ativo: ativo,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                required String nome,
                Value<String?> bandeira = const Value.absent(),
                Value<String?> cidade = const Value.absent(),
                Value<bool> ativo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PostosCompanion.insert(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                nome: nome,
                bandeira: bandeira,
                cidade: cidade,
                ativo: ativo,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PostosTable, PostoLinha>(table),
                  BaseReferences<_$BancoLocal, $PostosTable, PostoLinha>(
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

typedef $$PostosTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $PostosTable,
      PostoLinha,
      $$PostosTableFilterComposer,
      $$PostosTableOrderingComposer,
      $$PostosTableAnnotationComposer,
      $$PostosTableCreateCompanionBuilder,
      $$PostosTableUpdateCompanionBuilder,
      (PostoLinha, BaseReferences<_$BancoLocal, $PostosTable, PostoLinha>),
      PostoLinha,
      PrefetchHooks Function()
    >;
typedef $$ManutencoesTableCreateCompanionBuilder =
    ManutencoesCompanion Function({
      required String id,
      Value<String?> issuer,
      Value<String?> subject,
      Value<DateTime> criadoEm,
      Value<DateTime> atualizadoEm,
      Value<DateTime?> excluidoEm,
      required String veiculoId,
      required DateTime dataHora,
      required String tipo,
      required String categoria,
      Value<String?> descricao,
      Value<int?> pecasCentavos,
      Value<int?> maoDeObraCentavos,
      required int totalCentavos,
      Value<String?> oficina,
      Value<String?> observacao,
      Value<int> rowid,
    });
typedef $$ManutencoesTableUpdateCompanionBuilder =
    ManutencoesCompanion Function({
      Value<String> id,
      Value<String?> issuer,
      Value<String?> subject,
      Value<DateTime> criadoEm,
      Value<DateTime> atualizadoEm,
      Value<DateTime?> excluidoEm,
      Value<String> veiculoId,
      Value<DateTime> dataHora,
      Value<String> tipo,
      Value<String> categoria,
      Value<String?> descricao,
      Value<int?> pecasCentavos,
      Value<int?> maoDeObraCentavos,
      Value<int> totalCentavos,
      Value<String?> oficina,
      Value<String?> observacao,
      Value<int> rowid,
    });

class $$ManutencoesTableFilterComposer
    extends Composer<_$BancoLocal, $ManutencoesTable> {
  $$ManutencoesTableFilterComposer({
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

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dataHora => $composableBuilder(
    column: $table.dataHora,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoria => $composableBuilder(
    column: $table.categoria,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pecasCentavos => $composableBuilder(
    column: $table.pecasCentavos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maoDeObraCentavos => $composableBuilder(
    column: $table.maoDeObraCentavos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalCentavos => $composableBuilder(
    column: $table.totalCentavos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get oficina => $composableBuilder(
    column: $table.oficina,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ManutencoesTableOrderingComposer
    extends Composer<_$BancoLocal, $ManutencoesTable> {
  $$ManutencoesTableOrderingComposer({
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

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dataHora => $composableBuilder(
    column: $table.dataHora,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoria => $composableBuilder(
    column: $table.categoria,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pecasCentavos => $composableBuilder(
    column: $table.pecasCentavos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maoDeObraCentavos => $composableBuilder(
    column: $table.maoDeObraCentavos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalCentavos => $composableBuilder(
    column: $table.totalCentavos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get oficina => $composableBuilder(
    column: $table.oficina,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ManutencoesTableAnnotationComposer
    extends Composer<_$BancoLocal, $ManutencoesTable> {
  $$ManutencoesTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get veiculoId =>
      $composableBuilder(column: $table.veiculoId, builder: (column) => column);

  GeneratedColumn<DateTime> get dataHora =>
      $composableBuilder(column: $table.dataHora, builder: (column) => column);

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<String> get categoria =>
      $composableBuilder(column: $table.categoria, builder: (column) => column);

  GeneratedColumn<String> get descricao =>
      $composableBuilder(column: $table.descricao, builder: (column) => column);

  GeneratedColumn<int> get pecasCentavos => $composableBuilder(
    column: $table.pecasCentavos,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maoDeObraCentavos => $composableBuilder(
    column: $table.maoDeObraCentavos,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalCentavos => $composableBuilder(
    column: $table.totalCentavos,
    builder: (column) => column,
  );

  GeneratedColumn<String> get oficina =>
      $composableBuilder(column: $table.oficina, builder: (column) => column);

  GeneratedColumn<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => column,
  );
}

class $$ManutencoesTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $ManutencoesTable,
          ManutencaoLinha,
          $$ManutencoesTableFilterComposer,
          $$ManutencoesTableOrderingComposer,
          $$ManutencoesTableAnnotationComposer,
          $$ManutencoesTableCreateCompanionBuilder,
          $$ManutencoesTableUpdateCompanionBuilder,
          (
            ManutencaoLinha,
            BaseReferences<_$BancoLocal, $ManutencoesTable, ManutencaoLinha>,
          ),
          ManutencaoLinha,
          PrefetchHooks Function()
        > {
  $$ManutencoesTableTableManager(_$BancoLocal db, $ManutencoesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ManutencoesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ManutencoesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ManutencoesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                Value<String> veiculoId = const Value.absent(),
                Value<DateTime> dataHora = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<String> categoria = const Value.absent(),
                Value<String?> descricao = const Value.absent(),
                Value<int?> pecasCentavos = const Value.absent(),
                Value<int?> maoDeObraCentavos = const Value.absent(),
                Value<int> totalCentavos = const Value.absent(),
                Value<String?> oficina = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ManutencoesCompanion(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                dataHora: dataHora,
                tipo: tipo,
                categoria: categoria,
                descricao: descricao,
                pecasCentavos: pecasCentavos,
                maoDeObraCentavos: maoDeObraCentavos,
                totalCentavos: totalCentavos,
                oficina: oficina,
                observacao: observacao,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                required String veiculoId,
                required DateTime dataHora,
                required String tipo,
                required String categoria,
                Value<String?> descricao = const Value.absent(),
                Value<int?> pecasCentavos = const Value.absent(),
                Value<int?> maoDeObraCentavos = const Value.absent(),
                required int totalCentavos,
                Value<String?> oficina = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ManutencoesCompanion.insert(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                dataHora: dataHora,
                tipo: tipo,
                categoria: categoria,
                descricao: descricao,
                pecasCentavos: pecasCentavos,
                maoDeObraCentavos: maoDeObraCentavos,
                totalCentavos: totalCentavos,
                oficina: oficina,
                observacao: observacao,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ManutencoesTable, ManutencaoLinha>(table),
                  BaseReferences<
                    _$BancoLocal,
                    $ManutencoesTable,
                    ManutencaoLinha
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ManutencoesTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $ManutencoesTable,
      ManutencaoLinha,
      $$ManutencoesTableFilterComposer,
      $$ManutencoesTableOrderingComposer,
      $$ManutencoesTableAnnotationComposer,
      $$ManutencoesTableCreateCompanionBuilder,
      $$ManutencoesTableUpdateCompanionBuilder,
      (
        ManutencaoLinha,
        BaseReferences<_$BancoLocal, $ManutencoesTable, ManutencaoLinha>,
      ),
      ManutencaoLinha,
      PrefetchHooks Function()
    >;
typedef $$LembretesTableCreateCompanionBuilder = LembretesCompanion Function({
  required String id,
  Value<String?> issuer,
  Value<String?> subject,
  Value<DateTime> criadoEm,
  Value<DateTime> atualizadoEm,
  Value<DateTime?> excluidoEm,
  required String veiculoId,
  required String titulo,
  Value<String?> observacao,
  Value<DateTime?> dataAlvo,
  Value<int> horaNotificacaoMinutos,
  Value<int?> odometroAlvoKm,
  Value<int?> antecedenciaDias,
  Value<int?> antecedenciaKm,
  Value<int?> recorrenciaDias,
  Value<int?> recorrenciaMeses,
  Value<int?> recorrenciaKm,
  Value<String?> categoriaManutencao,
  Value<String?> manutencaoOrigemId,
  Value<String?> manutencaoConclusaoId,
  Value<String?> lembreteOrigemId,
  Value<DateTime?> concluidoEm,
  Value<int?> odometroConclusaoKm,
  Value<DateTime?> notificadoProximoEm,
  Value<DateTime?> notificadoVencidoEm,
  Value<int> revisaoCriterios,
  Value<int> rowid,
});
typedef $$LembretesTableUpdateCompanionBuilder = LembretesCompanion Function({
  Value<String> id,
  Value<String?> issuer,
  Value<String?> subject,
  Value<DateTime> criadoEm,
  Value<DateTime> atualizadoEm,
  Value<DateTime?> excluidoEm,
  Value<String> veiculoId,
  Value<String> titulo,
  Value<String?> observacao,
  Value<DateTime?> dataAlvo,
  Value<int> horaNotificacaoMinutos,
  Value<int?> odometroAlvoKm,
  Value<int?> antecedenciaDias,
  Value<int?> antecedenciaKm,
  Value<int?> recorrenciaDias,
  Value<int?> recorrenciaMeses,
  Value<int?> recorrenciaKm,
  Value<String?> categoriaManutencao,
  Value<String?> manutencaoOrigemId,
  Value<String?> manutencaoConclusaoId,
  Value<String?> lembreteOrigemId,
  Value<DateTime?> concluidoEm,
  Value<int?> odometroConclusaoKm,
  Value<DateTime?> notificadoProximoEm,
  Value<DateTime?> notificadoVencidoEm,
  Value<int> revisaoCriterios,
  Value<int> rowid,
});

class $$LembretesTableFilterComposer
    extends Composer<_$BancoLocal, $LembretesTable> {
  $$LembretesTableFilterComposer({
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

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dataAlvo => $composableBuilder(
    column: $table.dataAlvo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get horaNotificacaoMinutos => $composableBuilder(
    column: $table.horaNotificacaoMinutos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get odometroAlvoKm => $composableBuilder(
    column: $table.odometroAlvoKm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get antecedenciaDias => $composableBuilder(
    column: $table.antecedenciaDias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get antecedenciaKm => $composableBuilder(
    column: $table.antecedenciaKm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recorrenciaDias => $composableBuilder(
    column: $table.recorrenciaDias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recorrenciaMeses => $composableBuilder(
    column: $table.recorrenciaMeses,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recorrenciaKm => $composableBuilder(
    column: $table.recorrenciaKm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoriaManutencao => $composableBuilder(
    column: $table.categoriaManutencao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get manutencaoOrigemId => $composableBuilder(
    column: $table.manutencaoOrigemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get manutencaoConclusaoId => $composableBuilder(
    column: $table.manutencaoConclusaoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lembreteOrigemId => $composableBuilder(
    column: $table.lembreteOrigemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get concluidoEm => $composableBuilder(
    column: $table.concluidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get odometroConclusaoKm => $composableBuilder(
    column: $table.odometroConclusaoKm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get notificadoProximoEm => $composableBuilder(
    column: $table.notificadoProximoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get notificadoVencidoEm => $composableBuilder(
    column: $table.notificadoVencidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revisaoCriterios => $composableBuilder(
    column: $table.revisaoCriterios,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LembretesTableOrderingComposer
    extends Composer<_$BancoLocal, $LembretesTable> {
  $$LembretesTableOrderingComposer({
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

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dataAlvo => $composableBuilder(
    column: $table.dataAlvo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get horaNotificacaoMinutos => $composableBuilder(
    column: $table.horaNotificacaoMinutos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get odometroAlvoKm => $composableBuilder(
    column: $table.odometroAlvoKm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get antecedenciaDias => $composableBuilder(
    column: $table.antecedenciaDias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get antecedenciaKm => $composableBuilder(
    column: $table.antecedenciaKm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recorrenciaDias => $composableBuilder(
    column: $table.recorrenciaDias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recorrenciaMeses => $composableBuilder(
    column: $table.recorrenciaMeses,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recorrenciaKm => $composableBuilder(
    column: $table.recorrenciaKm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoriaManutencao => $composableBuilder(
    column: $table.categoriaManutencao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get manutencaoOrigemId => $composableBuilder(
    column: $table.manutencaoOrigemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get manutencaoConclusaoId => $composableBuilder(
    column: $table.manutencaoConclusaoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lembreteOrigemId => $composableBuilder(
    column: $table.lembreteOrigemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get concluidoEm => $composableBuilder(
    column: $table.concluidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get odometroConclusaoKm => $composableBuilder(
    column: $table.odometroConclusaoKm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get notificadoProximoEm => $composableBuilder(
    column: $table.notificadoProximoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get notificadoVencidoEm => $composableBuilder(
    column: $table.notificadoVencidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revisaoCriterios => $composableBuilder(
    column: $table.revisaoCriterios,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LembretesTableAnnotationComposer
    extends Composer<_$BancoLocal, $LembretesTable> {
  $$LembretesTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get veiculoId =>
      $composableBuilder(column: $table.veiculoId, builder: (column) => column);

  GeneratedColumn<String> get titulo =>
      $composableBuilder(column: $table.titulo, builder: (column) => column);

  GeneratedColumn<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dataAlvo =>
      $composableBuilder(column: $table.dataAlvo, builder: (column) => column);

  GeneratedColumn<int> get horaNotificacaoMinutos => $composableBuilder(
    column: $table.horaNotificacaoMinutos,
    builder: (column) => column,
  );

  GeneratedColumn<int> get odometroAlvoKm => $composableBuilder(
    column: $table.odometroAlvoKm,
    builder: (column) => column,
  );

  GeneratedColumn<int> get antecedenciaDias => $composableBuilder(
    column: $table.antecedenciaDias,
    builder: (column) => column,
  );

  GeneratedColumn<int> get antecedenciaKm => $composableBuilder(
    column: $table.antecedenciaKm,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recorrenciaDias => $composableBuilder(
    column: $table.recorrenciaDias,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recorrenciaMeses => $composableBuilder(
    column: $table.recorrenciaMeses,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recorrenciaKm => $composableBuilder(
    column: $table.recorrenciaKm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoriaManutencao => $composableBuilder(
    column: $table.categoriaManutencao,
    builder: (column) => column,
  );

  GeneratedColumn<String> get manutencaoOrigemId => $composableBuilder(
    column: $table.manutencaoOrigemId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get manutencaoConclusaoId => $composableBuilder(
    column: $table.manutencaoConclusaoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lembreteOrigemId => $composableBuilder(
    column: $table.lembreteOrigemId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get concluidoEm => $composableBuilder(
    column: $table.concluidoEm,
    builder: (column) => column,
  );

  GeneratedColumn<int> get odometroConclusaoKm => $composableBuilder(
    column: $table.odometroConclusaoKm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get notificadoProximoEm => $composableBuilder(
    column: $table.notificadoProximoEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get notificadoVencidoEm => $composableBuilder(
    column: $table.notificadoVencidoEm,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revisaoCriterios => $composableBuilder(
    column: $table.revisaoCriterios,
    builder: (column) => column,
  );
}

class $$LembretesTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $LembretesTable,
          LembreteLinha,
          $$LembretesTableFilterComposer,
          $$LembretesTableOrderingComposer,
          $$LembretesTableAnnotationComposer,
          $$LembretesTableCreateCompanionBuilder,
          $$LembretesTableUpdateCompanionBuilder,
          (
            LembreteLinha,
            BaseReferences<_$BancoLocal, $LembretesTable, LembreteLinha>,
          ),
          LembreteLinha,
          PrefetchHooks Function()
        > {
  $$LembretesTableTableManager(_$BancoLocal db, $LembretesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LembretesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LembretesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LembretesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                Value<String> veiculoId = const Value.absent(),
                Value<String> titulo = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<DateTime?> dataAlvo = const Value.absent(),
                Value<int> horaNotificacaoMinutos = const Value.absent(),
                Value<int?> odometroAlvoKm = const Value.absent(),
                Value<int?> antecedenciaDias = const Value.absent(),
                Value<int?> antecedenciaKm = const Value.absent(),
                Value<int?> recorrenciaDias = const Value.absent(),
                Value<int?> recorrenciaMeses = const Value.absent(),
                Value<int?> recorrenciaKm = const Value.absent(),
                Value<String?> categoriaManutencao = const Value.absent(),
                Value<String?> manutencaoOrigemId = const Value.absent(),
                Value<String?> manutencaoConclusaoId = const Value.absent(),
                Value<String?> lembreteOrigemId = const Value.absent(),
                Value<DateTime?> concluidoEm = const Value.absent(),
                Value<int?> odometroConclusaoKm = const Value.absent(),
                Value<DateTime?> notificadoProximoEm = const Value.absent(),
                Value<DateTime?> notificadoVencidoEm = const Value.absent(),
                Value<int> revisaoCriterios = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LembretesCompanion(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                titulo: titulo,
                observacao: observacao,
                dataAlvo: dataAlvo,
                horaNotificacaoMinutos: horaNotificacaoMinutos,
                odometroAlvoKm: odometroAlvoKm,
                antecedenciaDias: antecedenciaDias,
                antecedenciaKm: antecedenciaKm,
                recorrenciaDias: recorrenciaDias,
                recorrenciaMeses: recorrenciaMeses,
                recorrenciaKm: recorrenciaKm,
                categoriaManutencao: categoriaManutencao,
                manutencaoOrigemId: manutencaoOrigemId,
                manutencaoConclusaoId: manutencaoConclusaoId,
                lembreteOrigemId: lembreteOrigemId,
                concluidoEm: concluidoEm,
                odometroConclusaoKm: odometroConclusaoKm,
                notificadoProximoEm: notificadoProximoEm,
                notificadoVencidoEm: notificadoVencidoEm,
                revisaoCriterios: revisaoCriterios,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                required String veiculoId,
                required String titulo,
                Value<String?> observacao = const Value.absent(),
                Value<DateTime?> dataAlvo = const Value.absent(),
                Value<int> horaNotificacaoMinutos = const Value.absent(),
                Value<int?> odometroAlvoKm = const Value.absent(),
                Value<int?> antecedenciaDias = const Value.absent(),
                Value<int?> antecedenciaKm = const Value.absent(),
                Value<int?> recorrenciaDias = const Value.absent(),
                Value<int?> recorrenciaMeses = const Value.absent(),
                Value<int?> recorrenciaKm = const Value.absent(),
                Value<String?> categoriaManutencao = const Value.absent(),
                Value<String?> manutencaoOrigemId = const Value.absent(),
                Value<String?> manutencaoConclusaoId = const Value.absent(),
                Value<String?> lembreteOrigemId = const Value.absent(),
                Value<DateTime?> concluidoEm = const Value.absent(),
                Value<int?> odometroConclusaoKm = const Value.absent(),
                Value<DateTime?> notificadoProximoEm = const Value.absent(),
                Value<DateTime?> notificadoVencidoEm = const Value.absent(),
                Value<int> revisaoCriterios = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LembretesCompanion.insert(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                titulo: titulo,
                observacao: observacao,
                dataAlvo: dataAlvo,
                horaNotificacaoMinutos: horaNotificacaoMinutos,
                odometroAlvoKm: odometroAlvoKm,
                antecedenciaDias: antecedenciaDias,
                antecedenciaKm: antecedenciaKm,
                recorrenciaDias: recorrenciaDias,
                recorrenciaMeses: recorrenciaMeses,
                recorrenciaKm: recorrenciaKm,
                categoriaManutencao: categoriaManutencao,
                manutencaoOrigemId: manutencaoOrigemId,
                manutencaoConclusaoId: manutencaoConclusaoId,
                lembreteOrigemId: lembreteOrigemId,
                concluidoEm: concluidoEm,
                odometroConclusaoKm: odometroConclusaoKm,
                notificadoProximoEm: notificadoProximoEm,
                notificadoVencidoEm: notificadoVencidoEm,
                revisaoCriterios: revisaoCriterios,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LembretesTable, LembreteLinha>(table),
                  BaseReferences<_$BancoLocal, $LembretesTable, LembreteLinha>(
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

typedef $$LembretesTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $LembretesTable,
      LembreteLinha,
      $$LembretesTableFilterComposer,
      $$LembretesTableOrderingComposer,
      $$LembretesTableAnnotationComposer,
      $$LembretesTableCreateCompanionBuilder,
      $$LembretesTableUpdateCompanionBuilder,
      (
        LembreteLinha,
        BaseReferences<_$BancoLocal, $LembretesTable, LembreteLinha>,
      ),
      LembreteLinha,
      PrefetchHooks Function()
    >;
typedef $$NotificacoesLembretesTableCreateCompanionBuilder =
    NotificacoesLembretesCompanion Function({
      Value<int> id,
      required String escopoConta,
      required String lembreteId,
      required String criterio,
      required String estagio,
      Value<DateTime?> agendadaPara,
      Value<String?> fusoHorario,
      Value<int?> offsetMinutos,
      Value<int?> revisaoCriterios,
      Value<String?> titulo,
      Value<String?> corpo,
      Value<DateTime?> entregueEm,
    });
typedef $$NotificacoesLembretesTableUpdateCompanionBuilder =
    NotificacoesLembretesCompanion Function({
      Value<int> id,
      Value<String> escopoConta,
      Value<String> lembreteId,
      Value<String> criterio,
      Value<String> estagio,
      Value<DateTime?> agendadaPara,
      Value<String?> fusoHorario,
      Value<int?> offsetMinutos,
      Value<int?> revisaoCriterios,
      Value<String?> titulo,
      Value<String?> corpo,
      Value<DateTime?> entregueEm,
    });

class $$NotificacoesLembretesTableFilterComposer
    extends Composer<_$BancoLocal, $NotificacoesLembretesTable> {
  $$NotificacoesLembretesTableFilterComposer({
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

  ColumnFilters<String> get escopoConta => $composableBuilder(
    column: $table.escopoConta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lembreteId => $composableBuilder(
    column: $table.lembreteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get criterio => $composableBuilder(
    column: $table.criterio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get estagio => $composableBuilder(
    column: $table.estagio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get agendadaPara => $composableBuilder(
    column: $table.agendadaPara,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fusoHorario => $composableBuilder(
    column: $table.fusoHorario,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetMinutos => $composableBuilder(
    column: $table.offsetMinutos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revisaoCriterios => $composableBuilder(
    column: $table.revisaoCriterios,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get corpo => $composableBuilder(
    column: $table.corpo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get entregueEm => $composableBuilder(
    column: $table.entregueEm,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NotificacoesLembretesTableOrderingComposer
    extends Composer<_$BancoLocal, $NotificacoesLembretesTable> {
  $$NotificacoesLembretesTableOrderingComposer({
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

  ColumnOrderings<String> get escopoConta => $composableBuilder(
    column: $table.escopoConta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lembreteId => $composableBuilder(
    column: $table.lembreteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get criterio => $composableBuilder(
    column: $table.criterio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estagio => $composableBuilder(
    column: $table.estagio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get agendadaPara => $composableBuilder(
    column: $table.agendadaPara,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fusoHorario => $composableBuilder(
    column: $table.fusoHorario,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetMinutos => $composableBuilder(
    column: $table.offsetMinutos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revisaoCriterios => $composableBuilder(
    column: $table.revisaoCriterios,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titulo => $composableBuilder(
    column: $table.titulo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get corpo => $composableBuilder(
    column: $table.corpo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get entregueEm => $composableBuilder(
    column: $table.entregueEm,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NotificacoesLembretesTableAnnotationComposer
    extends Composer<_$BancoLocal, $NotificacoesLembretesTable> {
  $$NotificacoesLembretesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get escopoConta => $composableBuilder(
    column: $table.escopoConta,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lembreteId => $composableBuilder(
    column: $table.lembreteId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get criterio =>
      $composableBuilder(column: $table.criterio, builder: (column) => column);

  GeneratedColumn<String> get estagio =>
      $composableBuilder(column: $table.estagio, builder: (column) => column);

  GeneratedColumn<DateTime> get agendadaPara => $composableBuilder(
    column: $table.agendadaPara,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fusoHorario => $composableBuilder(
    column: $table.fusoHorario,
    builder: (column) => column,
  );

  GeneratedColumn<int> get offsetMinutos => $composableBuilder(
    column: $table.offsetMinutos,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revisaoCriterios => $composableBuilder(
    column: $table.revisaoCriterios,
    builder: (column) => column,
  );

  GeneratedColumn<String> get titulo =>
      $composableBuilder(column: $table.titulo, builder: (column) => column);

  GeneratedColumn<String> get corpo =>
      $composableBuilder(column: $table.corpo, builder: (column) => column);

  GeneratedColumn<DateTime> get entregueEm => $composableBuilder(
    column: $table.entregueEm,
    builder: (column) => column,
  );
}

class $$NotificacoesLembretesTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $NotificacoesLembretesTable,
          NotificacaoLembreteLinha,
          $$NotificacoesLembretesTableFilterComposer,
          $$NotificacoesLembretesTableOrderingComposer,
          $$NotificacoesLembretesTableAnnotationComposer,
          $$NotificacoesLembretesTableCreateCompanionBuilder,
          $$NotificacoesLembretesTableUpdateCompanionBuilder,
          (
            NotificacaoLembreteLinha,
            BaseReferences<
              _$BancoLocal,
              $NotificacoesLembretesTable,
              NotificacaoLembreteLinha
            >,
          ),
          NotificacaoLembreteLinha,
          PrefetchHooks Function()
        > {
  $$NotificacoesLembretesTableTableManager(
    _$BancoLocal db,
    $NotificacoesLembretesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificacoesLembretesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$NotificacoesLembretesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$NotificacoesLembretesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> escopoConta = const Value.absent(),
                Value<String> lembreteId = const Value.absent(),
                Value<String> criterio = const Value.absent(),
                Value<String> estagio = const Value.absent(),
                Value<DateTime?> agendadaPara = const Value.absent(),
                Value<String?> fusoHorario = const Value.absent(),
                Value<int?> offsetMinutos = const Value.absent(),
                Value<int?> revisaoCriterios = const Value.absent(),
                Value<String?> titulo = const Value.absent(),
                Value<String?> corpo = const Value.absent(),
                Value<DateTime?> entregueEm = const Value.absent(),
              }) => NotificacoesLembretesCompanion(
                id: id,
                escopoConta: escopoConta,
                lembreteId: lembreteId,
                criterio: criterio,
                estagio: estagio,
                agendadaPara: agendadaPara,
                fusoHorario: fusoHorario,
                offsetMinutos: offsetMinutos,
                revisaoCriterios: revisaoCriterios,
                titulo: titulo,
                corpo: corpo,
                entregueEm: entregueEm,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String escopoConta,
                required String lembreteId,
                required String criterio,
                required String estagio,
                Value<DateTime?> agendadaPara = const Value.absent(),
                Value<String?> fusoHorario = const Value.absent(),
                Value<int?> offsetMinutos = const Value.absent(),
                Value<int?> revisaoCriterios = const Value.absent(),
                Value<String?> titulo = const Value.absent(),
                Value<String?> corpo = const Value.absent(),
                Value<DateTime?> entregueEm = const Value.absent(),
              }) => NotificacoesLembretesCompanion.insert(
                id: id,
                escopoConta: escopoConta,
                lembreteId: lembreteId,
                criterio: criterio,
                estagio: estagio,
                agendadaPara: agendadaPara,
                fusoHorario: fusoHorario,
                offsetMinutos: offsetMinutos,
                revisaoCriterios: revisaoCriterios,
                titulo: titulo,
                corpo: corpo,
                entregueEm: entregueEm,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $NotificacoesLembretesTable,
                    NotificacaoLembreteLinha
                  >(table),
                  BaseReferences<
                    _$BancoLocal,
                    $NotificacoesLembretesTable,
                    NotificacaoLembreteLinha
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotificacoesLembretesTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $NotificacoesLembretesTable,
      NotificacaoLembreteLinha,
      $$NotificacoesLembretesTableFilterComposer,
      $$NotificacoesLembretesTableOrderingComposer,
      $$NotificacoesLembretesTableAnnotationComposer,
      $$NotificacoesLembretesTableCreateCompanionBuilder,
      $$NotificacoesLembretesTableUpdateCompanionBuilder,
      (
        NotificacaoLembreteLinha,
        BaseReferences<
          _$BancoLocal,
          $NotificacoesLembretesTable,
          NotificacaoLembreteLinha
        >,
      ),
      NotificacaoLembreteLinha,
      PrefetchHooks Function()
    >;
typedef $$EstadoNotificacoesEscopoTableCreateCompanionBuilder =
    EstadoNotificacoesEscopoCompanion Function({
      required String escopoConta,
      required String escopoOpaco,
      Value<int> geracaoRestauracao,
      Value<int> geracaoReconciliada,
      Value<int> rowid,
    });
typedef $$EstadoNotificacoesEscopoTableUpdateCompanionBuilder =
    EstadoNotificacoesEscopoCompanion Function({
      Value<String> escopoConta,
      Value<String> escopoOpaco,
      Value<int> geracaoRestauracao,
      Value<int> geracaoReconciliada,
      Value<int> rowid,
    });

class $$EstadoNotificacoesEscopoTableFilterComposer
    extends Composer<_$BancoLocal, $EstadoNotificacoesEscopoTable> {
  $$EstadoNotificacoesEscopoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get escopoConta => $composableBuilder(
    column: $table.escopoConta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get escopoOpaco => $composableBuilder(
    column: $table.escopoOpaco,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get geracaoRestauracao => $composableBuilder(
    column: $table.geracaoRestauracao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get geracaoReconciliada => $composableBuilder(
    column: $table.geracaoReconciliada,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EstadoNotificacoesEscopoTableOrderingComposer
    extends Composer<_$BancoLocal, $EstadoNotificacoesEscopoTable> {
  $$EstadoNotificacoesEscopoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get escopoConta => $composableBuilder(
    column: $table.escopoConta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get escopoOpaco => $composableBuilder(
    column: $table.escopoOpaco,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get geracaoRestauracao => $composableBuilder(
    column: $table.geracaoRestauracao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get geracaoReconciliada => $composableBuilder(
    column: $table.geracaoReconciliada,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EstadoNotificacoesEscopoTableAnnotationComposer
    extends Composer<_$BancoLocal, $EstadoNotificacoesEscopoTable> {
  $$EstadoNotificacoesEscopoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get escopoConta => $composableBuilder(
    column: $table.escopoConta,
    builder: (column) => column,
  );

  GeneratedColumn<String> get escopoOpaco => $composableBuilder(
    column: $table.escopoOpaco,
    builder: (column) => column,
  );

  GeneratedColumn<int> get geracaoRestauracao => $composableBuilder(
    column: $table.geracaoRestauracao,
    builder: (column) => column,
  );

  GeneratedColumn<int> get geracaoReconciliada => $composableBuilder(
    column: $table.geracaoReconciliada,
    builder: (column) => column,
  );
}

class $$EstadoNotificacoesEscopoTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $EstadoNotificacoesEscopoTable,
          EstadoNotificacoesEscopoLinha,
          $$EstadoNotificacoesEscopoTableFilterComposer,
          $$EstadoNotificacoesEscopoTableOrderingComposer,
          $$EstadoNotificacoesEscopoTableAnnotationComposer,
          $$EstadoNotificacoesEscopoTableCreateCompanionBuilder,
          $$EstadoNotificacoesEscopoTableUpdateCompanionBuilder,
          (
            EstadoNotificacoesEscopoLinha,
            BaseReferences<
              _$BancoLocal,
              $EstadoNotificacoesEscopoTable,
              EstadoNotificacoesEscopoLinha
            >,
          ),
          EstadoNotificacoesEscopoLinha,
          PrefetchHooks Function()
        > {
  $$EstadoNotificacoesEscopoTableTableManager(
    _$BancoLocal db,
    $EstadoNotificacoesEscopoTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EstadoNotificacoesEscopoTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$EstadoNotificacoesEscopoTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$EstadoNotificacoesEscopoTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> escopoConta = const Value.absent(),
                Value<String> escopoOpaco = const Value.absent(),
                Value<int> geracaoRestauracao = const Value.absent(),
                Value<int> geracaoReconciliada = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EstadoNotificacoesEscopoCompanion(
                escopoConta: escopoConta,
                escopoOpaco: escopoOpaco,
                geracaoRestauracao: geracaoRestauracao,
                geracaoReconciliada: geracaoReconciliada,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String escopoConta,
                required String escopoOpaco,
                Value<int> geracaoRestauracao = const Value.absent(),
                Value<int> geracaoReconciliada = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EstadoNotificacoesEscopoCompanion.insert(
                escopoConta: escopoConta,
                escopoOpaco: escopoOpaco,
                geracaoRestauracao: geracaoRestauracao,
                geracaoReconciliada: geracaoReconciliada,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $EstadoNotificacoesEscopoTable,
                    EstadoNotificacoesEscopoLinha
                  >(table),
                  BaseReferences<
                    _$BancoLocal,
                    $EstadoNotificacoesEscopoTable,
                    EstadoNotificacoesEscopoLinha
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EstadoNotificacoesEscopoTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $EstadoNotificacoesEscopoTable,
      EstadoNotificacoesEscopoLinha,
      $$EstadoNotificacoesEscopoTableFilterComposer,
      $$EstadoNotificacoesEscopoTableOrderingComposer,
      $$EstadoNotificacoesEscopoTableAnnotationComposer,
      $$EstadoNotificacoesEscopoTableCreateCompanionBuilder,
      $$EstadoNotificacoesEscopoTableUpdateCompanionBuilder,
      (
        EstadoNotificacoesEscopoLinha,
        BaseReferences<
          _$BancoLocal,
          $EstadoNotificacoesEscopoTable,
          EstadoNotificacoesEscopoLinha
        >,
      ),
      EstadoNotificacoesEscopoLinha,
      PrefetchHooks Function()
    >;
typedef $$CategoriasFinanceirasTableCreateCompanionBuilder =
    CategoriasFinanceirasCompanion Function({
      required String id,
      Value<String?> issuer,
      Value<String?> subject,
      Value<DateTime> criadoEm,
      Value<DateTime> atualizadoEm,
      Value<DateTime?> excluidoEm,
      required String tipo,
      required String nome,
      required String nomeNormalizado,
      Value<bool> ativa,
      Value<int> rowid,
    });
typedef $$CategoriasFinanceirasTableUpdateCompanionBuilder =
    CategoriasFinanceirasCompanion Function({
      Value<String> id,
      Value<String?> issuer,
      Value<String?> subject,
      Value<DateTime> criadoEm,
      Value<DateTime> atualizadoEm,
      Value<DateTime?> excluidoEm,
      Value<String> tipo,
      Value<String> nome,
      Value<String> nomeNormalizado,
      Value<bool> ativa,
      Value<int> rowid,
    });

class $$CategoriasFinanceirasTableFilterComposer
    extends Composer<_$BancoLocal, $CategoriasFinanceirasTable> {
  $$CategoriasFinanceirasTableFilterComposer({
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

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nomeNormalizado => $composableBuilder(
    column: $table.nomeNormalizado,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ativa => $composableBuilder(
    column: $table.ativa,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CategoriasFinanceirasTableOrderingComposer
    extends Composer<_$BancoLocal, $CategoriasFinanceirasTable> {
  $$CategoriasFinanceirasTableOrderingComposer({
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

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nomeNormalizado => $composableBuilder(
    column: $table.nomeNormalizado,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ativa => $composableBuilder(
    column: $table.ativa,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriasFinanceirasTableAnnotationComposer
    extends Composer<_$BancoLocal, $CategoriasFinanceirasTable> {
  $$CategoriasFinanceirasTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<String> get nome =>
      $composableBuilder(column: $table.nome, builder: (column) => column);

  GeneratedColumn<String> get nomeNormalizado => $composableBuilder(
    column: $table.nomeNormalizado,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get ativa =>
      $composableBuilder(column: $table.ativa, builder: (column) => column);
}

class $$CategoriasFinanceirasTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $CategoriasFinanceirasTable,
          CategoriaFinanceiraLinha,
          $$CategoriasFinanceirasTableFilterComposer,
          $$CategoriasFinanceirasTableOrderingComposer,
          $$CategoriasFinanceirasTableAnnotationComposer,
          $$CategoriasFinanceirasTableCreateCompanionBuilder,
          $$CategoriasFinanceirasTableUpdateCompanionBuilder,
          (
            CategoriaFinanceiraLinha,
            BaseReferences<
              _$BancoLocal,
              $CategoriasFinanceirasTable,
              CategoriaFinanceiraLinha
            >,
          ),
          CategoriaFinanceiraLinha,
          PrefetchHooks Function()
        > {
  $$CategoriasFinanceirasTableTableManager(
    _$BancoLocal db,
    $CategoriasFinanceirasTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriasFinanceirasTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CategoriasFinanceirasTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CategoriasFinanceirasTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<String> nome = const Value.absent(),
                Value<String> nomeNormalizado = const Value.absent(),
                Value<bool> ativa = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriasFinanceirasCompanion(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                tipo: tipo,
                nome: nome,
                nomeNormalizado: nomeNormalizado,
                ativa: ativa,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                required String tipo,
                required String nome,
                required String nomeNormalizado,
                Value<bool> ativa = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriasFinanceirasCompanion.insert(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                tipo: tipo,
                nome: nome,
                nomeNormalizado: nomeNormalizado,
                ativa: ativa,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CategoriasFinanceirasTable,
                    CategoriaFinanceiraLinha
                  >(table),
                  BaseReferences<
                    _$BancoLocal,
                    $CategoriasFinanceirasTable,
                    CategoriaFinanceiraLinha
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CategoriasFinanceirasTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $CategoriasFinanceirasTable,
      CategoriaFinanceiraLinha,
      $$CategoriasFinanceirasTableFilterComposer,
      $$CategoriasFinanceirasTableOrderingComposer,
      $$CategoriasFinanceirasTableAnnotationComposer,
      $$CategoriasFinanceirasTableCreateCompanionBuilder,
      $$CategoriasFinanceirasTableUpdateCompanionBuilder,
      (
        CategoriaFinanceiraLinha,
        BaseReferences<
          _$BancoLocal,
          $CategoriasFinanceirasTable,
          CategoriaFinanceiraLinha
        >,
      ),
      CategoriaFinanceiraLinha,
      PrefetchHooks Function()
    >;
typedef $$DespesasTableCreateCompanionBuilder = DespesasCompanion Function({
  required String id,
  Value<String?> issuer,
  Value<String?> subject,
  Value<DateTime> criadoEm,
  Value<DateTime> atualizadoEm,
  Value<DateTime?> excluidoEm,
  required String veiculoId,
  required DateTime dataHora,
  Value<String?> categoriaPadrao,
  Value<String?> categoriaId,
  Value<String?> descricao,
  required int valorCentavos,
  Value<String?> formaPagamento,
  Value<String?> estabelecimento,
  Value<String?> observacao,
  Value<int> rowid,
});
typedef $$DespesasTableUpdateCompanionBuilder = DespesasCompanion Function({
  Value<String> id,
  Value<String?> issuer,
  Value<String?> subject,
  Value<DateTime> criadoEm,
  Value<DateTime> atualizadoEm,
  Value<DateTime?> excluidoEm,
  Value<String> veiculoId,
  Value<DateTime> dataHora,
  Value<String?> categoriaPadrao,
  Value<String?> categoriaId,
  Value<String?> descricao,
  Value<int> valorCentavos,
  Value<String?> formaPagamento,
  Value<String?> estabelecimento,
  Value<String?> observacao,
  Value<int> rowid,
});

class $$DespesasTableFilterComposer
    extends Composer<_$BancoLocal, $DespesasTable> {
  $$DespesasTableFilterComposer({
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

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dataHora => $composableBuilder(
    column: $table.dataHora,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoriaPadrao => $composableBuilder(
    column: $table.categoriaPadrao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoriaId => $composableBuilder(
    column: $table.categoriaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get valorCentavos => $composableBuilder(
    column: $table.valorCentavos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get formaPagamento => $composableBuilder(
    column: $table.formaPagamento,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get estabelecimento => $composableBuilder(
    column: $table.estabelecimento,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DespesasTableOrderingComposer
    extends Composer<_$BancoLocal, $DespesasTable> {
  $$DespesasTableOrderingComposer({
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

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dataHora => $composableBuilder(
    column: $table.dataHora,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoriaPadrao => $composableBuilder(
    column: $table.categoriaPadrao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoriaId => $composableBuilder(
    column: $table.categoriaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get valorCentavos => $composableBuilder(
    column: $table.valorCentavos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get formaPagamento => $composableBuilder(
    column: $table.formaPagamento,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estabelecimento => $composableBuilder(
    column: $table.estabelecimento,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DespesasTableAnnotationComposer
    extends Composer<_$BancoLocal, $DespesasTable> {
  $$DespesasTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get veiculoId =>
      $composableBuilder(column: $table.veiculoId, builder: (column) => column);

  GeneratedColumn<DateTime> get dataHora =>
      $composableBuilder(column: $table.dataHora, builder: (column) => column);

  GeneratedColumn<String> get categoriaPadrao => $composableBuilder(
    column: $table.categoriaPadrao,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoriaId => $composableBuilder(
    column: $table.categoriaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get descricao =>
      $composableBuilder(column: $table.descricao, builder: (column) => column);

  GeneratedColumn<int> get valorCentavos => $composableBuilder(
    column: $table.valorCentavos,
    builder: (column) => column,
  );

  GeneratedColumn<String> get formaPagamento => $composableBuilder(
    column: $table.formaPagamento,
    builder: (column) => column,
  );

  GeneratedColumn<String> get estabelecimento => $composableBuilder(
    column: $table.estabelecimento,
    builder: (column) => column,
  );

  GeneratedColumn<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => column,
  );
}

class $$DespesasTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $DespesasTable,
          DespesaLinha,
          $$DespesasTableFilterComposer,
          $$DespesasTableOrderingComposer,
          $$DespesasTableAnnotationComposer,
          $$DespesasTableCreateCompanionBuilder,
          $$DespesasTableUpdateCompanionBuilder,
          (
            DespesaLinha,
            BaseReferences<_$BancoLocal, $DespesasTable, DespesaLinha>,
          ),
          DespesaLinha,
          PrefetchHooks Function()
        > {
  $$DespesasTableTableManager(_$BancoLocal db, $DespesasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DespesasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DespesasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DespesasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                Value<String> veiculoId = const Value.absent(),
                Value<DateTime> dataHora = const Value.absent(),
                Value<String?> categoriaPadrao = const Value.absent(),
                Value<String?> categoriaId = const Value.absent(),
                Value<String?> descricao = const Value.absent(),
                Value<int> valorCentavos = const Value.absent(),
                Value<String?> formaPagamento = const Value.absent(),
                Value<String?> estabelecimento = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DespesasCompanion(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                dataHora: dataHora,
                categoriaPadrao: categoriaPadrao,
                categoriaId: categoriaId,
                descricao: descricao,
                valorCentavos: valorCentavos,
                formaPagamento: formaPagamento,
                estabelecimento: estabelecimento,
                observacao: observacao,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                required String veiculoId,
                required DateTime dataHora,
                Value<String?> categoriaPadrao = const Value.absent(),
                Value<String?> categoriaId = const Value.absent(),
                Value<String?> descricao = const Value.absent(),
                required int valorCentavos,
                Value<String?> formaPagamento = const Value.absent(),
                Value<String?> estabelecimento = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DespesasCompanion.insert(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                dataHora: dataHora,
                categoriaPadrao: categoriaPadrao,
                categoriaId: categoriaId,
                descricao: descricao,
                valorCentavos: valorCentavos,
                formaPagamento: formaPagamento,
                estabelecimento: estabelecimento,
                observacao: observacao,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DespesasTable, DespesaLinha>(table),
                  BaseReferences<_$BancoLocal, $DespesasTable, DespesaLinha>(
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

typedef $$DespesasTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $DespesasTable,
      DespesaLinha,
      $$DespesasTableFilterComposer,
      $$DespesasTableOrderingComposer,
      $$DespesasTableAnnotationComposer,
      $$DespesasTableCreateCompanionBuilder,
      $$DespesasTableUpdateCompanionBuilder,
      (
        DespesaLinha,
        BaseReferences<_$BancoLocal, $DespesasTable, DespesaLinha>,
      ),
      DespesaLinha,
      PrefetchHooks Function()
    >;
typedef $$ReceitasTableCreateCompanionBuilder = ReceitasCompanion Function({
  required String id,
  Value<String?> issuer,
  Value<String?> subject,
  Value<DateTime> criadoEm,
  Value<DateTime> atualizadoEm,
  Value<DateTime?> excluidoEm,
  required String veiculoId,
  required DateTime dataHora,
  Value<String?> categoriaPadrao,
  Value<String?> categoriaId,
  Value<String?> descricao,
  required int valorCentavos,
  Value<String?> formaRecebimento,
  Value<String?> origem,
  Value<String?> observacao,
  Value<int> rowid,
});
typedef $$ReceitasTableUpdateCompanionBuilder = ReceitasCompanion Function({
  Value<String> id,
  Value<String?> issuer,
  Value<String?> subject,
  Value<DateTime> criadoEm,
  Value<DateTime> atualizadoEm,
  Value<DateTime?> excluidoEm,
  Value<String> veiculoId,
  Value<DateTime> dataHora,
  Value<String?> categoriaPadrao,
  Value<String?> categoriaId,
  Value<String?> descricao,
  Value<int> valorCentavos,
  Value<String?> formaRecebimento,
  Value<String?> origem,
  Value<String?> observacao,
  Value<int> rowid,
});

class $$ReceitasTableFilterComposer
    extends Composer<_$BancoLocal, $ReceitasTable> {
  $$ReceitasTableFilterComposer({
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

  ColumnFilters<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dataHora => $composableBuilder(
    column: $table.dataHora,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoriaPadrao => $composableBuilder(
    column: $table.categoriaPadrao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoriaId => $composableBuilder(
    column: $table.categoriaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get valorCentavos => $composableBuilder(
    column: $table.valorCentavos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get formaRecebimento => $composableBuilder(
    column: $table.formaRecebimento,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origem => $composableBuilder(
    column: $table.origem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReceitasTableOrderingComposer
    extends Composer<_$BancoLocal, $ReceitasTable> {
  $$ReceitasTableOrderingComposer({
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

  ColumnOrderings<DateTime> get criadoEm => $composableBuilder(
    column: $table.criadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get veiculoId => $composableBuilder(
    column: $table.veiculoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dataHora => $composableBuilder(
    column: $table.dataHora,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoriaPadrao => $composableBuilder(
    column: $table.categoriaPadrao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoriaId => $composableBuilder(
    column: $table.categoriaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get valorCentavos => $composableBuilder(
    column: $table.valorCentavos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get formaRecebimento => $composableBuilder(
    column: $table.formaRecebimento,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origem => $composableBuilder(
    column: $table.origem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReceitasTableAnnotationComposer
    extends Composer<_$BancoLocal, $ReceitasTable> {
  $$ReceitasTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get criadoEm =>
      $composableBuilder(column: $table.criadoEm, builder: (column) => column);

  GeneratedColumn<DateTime> get atualizadoEm => $composableBuilder(
    column: $table.atualizadoEm,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get excluidoEm => $composableBuilder(
    column: $table.excluidoEm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get veiculoId =>
      $composableBuilder(column: $table.veiculoId, builder: (column) => column);

  GeneratedColumn<DateTime> get dataHora =>
      $composableBuilder(column: $table.dataHora, builder: (column) => column);

  GeneratedColumn<String> get categoriaPadrao => $composableBuilder(
    column: $table.categoriaPadrao,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoriaId => $composableBuilder(
    column: $table.categoriaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get descricao =>
      $composableBuilder(column: $table.descricao, builder: (column) => column);

  GeneratedColumn<int> get valorCentavos => $composableBuilder(
    column: $table.valorCentavos,
    builder: (column) => column,
  );

  GeneratedColumn<String> get formaRecebimento => $composableBuilder(
    column: $table.formaRecebimento,
    builder: (column) => column,
  );

  GeneratedColumn<String> get origem =>
      $composableBuilder(column: $table.origem, builder: (column) => column);

  GeneratedColumn<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => column,
  );
}

class $$ReceitasTableTableManager
    extends
        RootTableManager<
          _$BancoLocal,
          $ReceitasTable,
          ReceitaLinha,
          $$ReceitasTableFilterComposer,
          $$ReceitasTableOrderingComposer,
          $$ReceitasTableAnnotationComposer,
          $$ReceitasTableCreateCompanionBuilder,
          $$ReceitasTableUpdateCompanionBuilder,
          (
            ReceitaLinha,
            BaseReferences<_$BancoLocal, $ReceitasTable, ReceitaLinha>,
          ),
          ReceitaLinha,
          PrefetchHooks Function()
        > {
  $$ReceitasTableTableManager(_$BancoLocal db, $ReceitasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReceitasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReceitasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReceitasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                Value<String> veiculoId = const Value.absent(),
                Value<DateTime> dataHora = const Value.absent(),
                Value<String?> categoriaPadrao = const Value.absent(),
                Value<String?> categoriaId = const Value.absent(),
                Value<String?> descricao = const Value.absent(),
                Value<int> valorCentavos = const Value.absent(),
                Value<String?> formaRecebimento = const Value.absent(),
                Value<String?> origem = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReceitasCompanion(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                dataHora: dataHora,
                categoriaPadrao: categoriaPadrao,
                categoriaId: categoriaId,
                descricao: descricao,
                valorCentavos: valorCentavos,
                formaRecebimento: formaRecebimento,
                origem: origem,
                observacao: observacao,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> issuer = const Value.absent(),
                Value<String?> subject = const Value.absent(),
                Value<DateTime> criadoEm = const Value.absent(),
                Value<DateTime> atualizadoEm = const Value.absent(),
                Value<DateTime?> excluidoEm = const Value.absent(),
                required String veiculoId,
                required DateTime dataHora,
                Value<String?> categoriaPadrao = const Value.absent(),
                Value<String?> categoriaId = const Value.absent(),
                Value<String?> descricao = const Value.absent(),
                required int valorCentavos,
                Value<String?> formaRecebimento = const Value.absent(),
                Value<String?> origem = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReceitasCompanion.insert(
                id: id,
                issuer: issuer,
                subject: subject,
                criadoEm: criadoEm,
                atualizadoEm: atualizadoEm,
                excluidoEm: excluidoEm,
                veiculoId: veiculoId,
                dataHora: dataHora,
                categoriaPadrao: categoriaPadrao,
                categoriaId: categoriaId,
                descricao: descricao,
                valorCentavos: valorCentavos,
                formaRecebimento: formaRecebimento,
                origem: origem,
                observacao: observacao,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReceitasTable, ReceitaLinha>(table),
                  BaseReferences<_$BancoLocal, $ReceitasTable, ReceitaLinha>(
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

typedef $$ReceitasTableProcessedTableManager =
    ProcessedTableManager<
      _$BancoLocal,
      $ReceitasTable,
      ReceitaLinha,
      $$ReceitasTableFilterComposer,
      $$ReceitasTableOrderingComposer,
      $$ReceitasTableAnnotationComposer,
      $$ReceitasTableCreateCompanionBuilder,
      $$ReceitasTableUpdateCompanionBuilder,
      (
        ReceitaLinha,
        BaseReferences<_$BancoLocal, $ReceitasTable, ReceitaLinha>,
      ),
      ReceitaLinha,
      PrefetchHooks Function()
    >;

class $BancoLocalManager {
  final _$BancoLocal _db;
  $BancoLocalManager(this._db);
  $$VeiculosTableTableManager get veiculos =>
      $$VeiculosTableTableManager(_db, _db.veiculos);
  $$VeiculoCombustiveisTableTableManager get veiculoCombustiveis =>
      $$VeiculoCombustiveisTableTableManager(_db, _db.veiculoCombustiveis);
  $$LeiturasOdometroTableTableManager get leiturasOdometro =>
      $$LeiturasOdometroTableTableManager(_db, _db.leiturasOdometro);
  $$AbastecimentosTableTableManager get abastecimentos =>
      $$AbastecimentosTableTableManager(_db, _db.abastecimentos);
  $$PostosTableTableManager get postos =>
      $$PostosTableTableManager(_db, _db.postos);
  $$ManutencoesTableTableManager get manutencoes =>
      $$ManutencoesTableTableManager(_db, _db.manutencoes);
  $$LembretesTableTableManager get lembretes =>
      $$LembretesTableTableManager(_db, _db.lembretes);
  $$NotificacoesLembretesTableTableManager get notificacoesLembretes =>
      $$NotificacoesLembretesTableTableManager(_db, _db.notificacoesLembretes);
  $$EstadoNotificacoesEscopoTableTableManager get estadoNotificacoesEscopo =>
      $$EstadoNotificacoesEscopoTableTableManager(
        _db,
        _db.estadoNotificacoesEscopo,
      );
  $$CategoriasFinanceirasTableTableManager get categoriasFinanceiras =>
      $$CategoriasFinanceirasTableTableManager(_db, _db.categoriasFinanceiras);
  $$DespesasTableTableManager get despesas =>
      $$DespesasTableTableManager(_db, _db.despesas);
  $$ReceitasTableTableManager get receitas =>
      $$ReceitasTableTableManager(_db, _db.receitas);
}
