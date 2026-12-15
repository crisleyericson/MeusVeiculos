// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'base_fixture_migracao.dart';

// ignore_for_file: type=lint
class $ItensFixtureMigracaoTable extends ItensFixtureMigracao
    with TableInfo<$ItensFixtureMigracaoTable, ItensFixtureMigracaoData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ItensFixtureMigracaoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
  @override
  List<GeneratedColumn> get $columns => [id, descricao, observacao];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'itens_fixture_migracao';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItensFixtureMigracaoData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('descricao')) {
      context.handle(
        _descricaoMeta,
        descricao.isAcceptableOrUnknown(data['descricao']!, _descricaoMeta),
      );
    } else if (isInserting) {
      context.missing(_descricaoMeta);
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
  ItensFixtureMigracaoData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItensFixtureMigracaoData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      descricao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descricao'],
      )!,
      observacao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao'],
      ),
    );
  }

  @override
  $ItensFixtureMigracaoTable createAlias(String alias) {
    return $ItensFixtureMigracaoTable(attachedDatabase, alias);
  }
}

class ItensFixtureMigracaoData extends DataClass
    implements Insertable<ItensFixtureMigracaoData> {
  final String id;
  final String descricao;
  final String? observacao;
  const ItensFixtureMigracaoData({
    required this.id,
    required this.descricao,
    this.observacao,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['descricao'] = Variable<String>(descricao);
    if (!nullToAbsent || observacao != null) {
      map['observacao'] = Variable<String>(observacao);
    }
    return map;
  }

  ItensFixtureMigracaoCompanion toCompanion(bool nullToAbsent) {
    return ItensFixtureMigracaoCompanion(
      id: Value(id),
      descricao: Value(descricao),
      observacao: observacao == null && nullToAbsent
          ? const Value.absent()
          : Value(observacao),
    );
  }

  factory ItensFixtureMigracaoData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItensFixtureMigracaoData(
      id: serializer.fromJson<String>(json['id']),
      descricao: serializer.fromJson<String>(json['descricao']),
      observacao: serializer.fromJson<String?>(json['observacao']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'descricao': serializer.toJson<String>(descricao),
      'observacao': serializer.toJson<String?>(observacao),
    };
  }

  ItensFixtureMigracaoData copyWith({
    String? id,
    String? descricao,
    Value<String?> observacao = const Value.absent(),
  }) => ItensFixtureMigracaoData(
    id: id ?? this.id,
    descricao: descricao ?? this.descricao,
    observacao: observacao.present ? observacao.value : this.observacao,
  );
  ItensFixtureMigracaoData copyWithCompanion(
    ItensFixtureMigracaoCompanion data,
  ) {
    return ItensFixtureMigracaoData(
      id: data.id.present ? data.id.value : this.id,
      descricao: data.descricao.present ? data.descricao.value : this.descricao,
      observacao: data.observacao.present
          ? data.observacao.value
          : this.observacao,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItensFixtureMigracaoData(')
          ..write('id: $id, ')
          ..write('descricao: $descricao, ')
          ..write('observacao: $observacao')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, descricao, observacao);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItensFixtureMigracaoData &&
          other.id == this.id &&
          other.descricao == this.descricao &&
          other.observacao == this.observacao);
}

class ItensFixtureMigracaoCompanion
    extends UpdateCompanion<ItensFixtureMigracaoData> {
  final Value<String> id;
  final Value<String> descricao;
  final Value<String?> observacao;
  final Value<int> rowid;
  const ItensFixtureMigracaoCompanion({
    this.id = const Value.absent(),
    this.descricao = const Value.absent(),
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ItensFixtureMigracaoCompanion.insert({
    required String id,
    required String descricao,
    this.observacao = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       descricao = Value(descricao);
  static Insertable<ItensFixtureMigracaoData> custom({
    Expression<String>? id,
    Expression<String>? descricao,
    Expression<String>? observacao,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (descricao != null) 'descricao': descricao,
      if (observacao != null) 'observacao': observacao,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ItensFixtureMigracaoCompanion copyWith({
    Value<String>? id,
    Value<String>? descricao,
    Value<String?>? observacao,
    Value<int>? rowid,
  }) {
    return ItensFixtureMigracaoCompanion(
      id: id ?? this.id,
      descricao: descricao ?? this.descricao,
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
    if (descricao.present) {
      map['descricao'] = Variable<String>(descricao.value);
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
    return (StringBuffer('ItensFixtureMigracaoCompanion(')
          ..write('id: $id, ')
          ..write('descricao: $descricao, ')
          ..write('observacao: $observacao, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$BaseFixtureMigracao extends GeneratedDatabase {
  _$BaseFixtureMigracao(QueryExecutor e) : super(e);
  $BaseFixtureMigracaoManager get managers => $BaseFixtureMigracaoManager(this);
  late final $ItensFixtureMigracaoTable itensFixtureMigracao =
      $ItensFixtureMigracaoTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [itensFixtureMigracao];
}

typedef $$ItensFixtureMigracaoTableCreateCompanionBuilder =
    ItensFixtureMigracaoCompanion Function({
      required String id,
      required String descricao,
      Value<String?> observacao,
      Value<int> rowid,
    });
typedef $$ItensFixtureMigracaoTableUpdateCompanionBuilder =
    ItensFixtureMigracaoCompanion Function({
      Value<String> id,
      Value<String> descricao,
      Value<String?> observacao,
      Value<int> rowid,
    });

class $$ItensFixtureMigracaoTableFilterComposer
    extends Composer<_$BaseFixtureMigracao, $ItensFixtureMigracaoTable> {
  $$ItensFixtureMigracaoTableFilterComposer({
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

  ColumnFilters<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ItensFixtureMigracaoTableOrderingComposer
    extends Composer<_$BaseFixtureMigracao, $ItensFixtureMigracaoTable> {
  $$ItensFixtureMigracaoTableOrderingComposer({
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

  ColumnOrderings<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ItensFixtureMigracaoTableAnnotationComposer
    extends Composer<_$BaseFixtureMigracao, $ItensFixtureMigracaoTable> {
  $$ItensFixtureMigracaoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get descricao =>
      $composableBuilder(column: $table.descricao, builder: (column) => column);

  GeneratedColumn<String> get observacao => $composableBuilder(
    column: $table.observacao,
    builder: (column) => column,
  );
}

class $$ItensFixtureMigracaoTableTableManager
    extends
        RootTableManager<
          _$BaseFixtureMigracao,
          $ItensFixtureMigracaoTable,
          ItensFixtureMigracaoData,
          $$ItensFixtureMigracaoTableFilterComposer,
          $$ItensFixtureMigracaoTableOrderingComposer,
          $$ItensFixtureMigracaoTableAnnotationComposer,
          $$ItensFixtureMigracaoTableCreateCompanionBuilder,
          $$ItensFixtureMigracaoTableUpdateCompanionBuilder,
          (
            ItensFixtureMigracaoData,
            BaseReferences<
              _$BaseFixtureMigracao,
              $ItensFixtureMigracaoTable,
              ItensFixtureMigracaoData
            >,
          ),
          ItensFixtureMigracaoData,
          PrefetchHooks Function()
        > {
  $$ItensFixtureMigracaoTableTableManager(
    _$BaseFixtureMigracao db,
    $ItensFixtureMigracaoTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ItensFixtureMigracaoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ItensFixtureMigracaoTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ItensFixtureMigracaoTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> descricao = const Value.absent(),
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ItensFixtureMigracaoCompanion(
                id: id,
                descricao: descricao,
                observacao: observacao,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String descricao,
                Value<String?> observacao = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ItensFixtureMigracaoCompanion.insert(
                id: id,
                descricao: descricao,
                observacao: observacao,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $ItensFixtureMigracaoTable,
                    ItensFixtureMigracaoData
                  >(table),
                  BaseReferences<
                    _$BaseFixtureMigracao,
                    $ItensFixtureMigracaoTable,
                    ItensFixtureMigracaoData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ItensFixtureMigracaoTableProcessedTableManager =
    ProcessedTableManager<
      _$BaseFixtureMigracao,
      $ItensFixtureMigracaoTable,
      ItensFixtureMigracaoData,
      $$ItensFixtureMigracaoTableFilterComposer,
      $$ItensFixtureMigracaoTableOrderingComposer,
      $$ItensFixtureMigracaoTableAnnotationComposer,
      $$ItensFixtureMigracaoTableCreateCompanionBuilder,
      $$ItensFixtureMigracaoTableUpdateCompanionBuilder,
      (
        ItensFixtureMigracaoData,
        BaseReferences<
          _$BaseFixtureMigracao,
          $ItensFixtureMigracaoTable,
          ItensFixtureMigracaoData
        >,
      ),
      ItensFixtureMigracaoData,
      PrefetchHooks Function()
    >;

class $BaseFixtureMigracaoManager {
  final _$BaseFixtureMigracao _db;
  $BaseFixtureMigracaoManager(this._db);
  $$ItensFixtureMigracaoTableTableManager get itensFixtureMigracao =>
      $$ItensFixtureMigracaoTableTableManager(_db, _db.itensFixtureMigracao);
}
