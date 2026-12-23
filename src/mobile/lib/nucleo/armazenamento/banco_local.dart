import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:path_provider/path_provider.dart';

import '../../funcionalidades/financeiro/dados/tabelas/financeiro.dart';
import '../../funcionalidades/lembretes/dados/tabelas/lembretes.dart';
import '../../funcionalidades/veiculos/dados/tabelas/registros.dart';
import '../../funcionalidades/veiculos/dados/tabelas/veiculos.dart';

part 'banco_local.g.dart';

/// Gera um identificador opaco e estavel para um registro local.
///
/// Nao e sequencial nem reversivel para um indice de insercao: combina o
/// instante atual com bytes aleatorios (ver D-02 em 01-CONTEXT.md). Usa
/// apenas `dart:math`, sem dependencia externa adicional.
String gerarIdOpaco() {
  final agora = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final aleatorio = Random.secure().nextInt(1 << 32).toRadixString(36);
  return '$agora-$aleatorio';
}

QueryExecutor _abrirConexaoLocal() {
  return driftDatabase(
    name: 'meus_veiculos',
    native: DriftNativeOptions(
      databaseDirectory: getApplicationSupportDirectory,
    ),
  );
}

/// Banco de dados local (SQLite via Drift) do aplicativo.
///
/// Aberto exclusivamente atraves do helper `drift_flutter`, que resolve o
/// diretorio privado de dados da plataforma (nunca um caminho fixo ou a
/// pasta do projeto). Nenhuma camada de UI deve importar este arquivo
/// diretamente; a composicao acontece no bootstrap (`lib/main.dart`).
///
/// O schema v2 preserva os registros v1 e acrescenta os campos de cadastro
/// opcionais para permitir a leitura de legados sem inventar dados.
@DriftDatabase(
  tables: [
    Veiculos,
    VeiculoCombustiveis,
    LeiturasOdometro,
    Abastecimentos,
    Postos,
    Manutencoes,
    Lembretes,
    NotificacoesLembretes,
    EstadoNotificacoesEscopo,
    CategoriasFinanceiras,
    Despesas,
    Receitas,
  ],
)
class BancoLocal extends _$BancoLocal {
  /// [repararSchemaIntermediario7] só é verdadeiro por padrão em builds de
  /// desenvolvimento (`kDebugMode`, pacote `.debug`): cura bases que ficaram no
  /// schema 7 intermediário (anterior à revisão persistente dos critérios).
  /// Builds de produção (pacote pessoal) nunca reparam: schema inesperado
  /// falha de forma explícita.
  BancoLocal({this.repararSchemaIntermediario7 = kDebugMode})
    : super(_abrirConexaoLocal());

  BancoLocal.comExecutor(
    super.executor, {
    this.repararSchemaIntermediario7 = false,
  });

  final bool repararSchemaIntermediario7;

  @override
  int get schemaVersion => 8;

  Future<void> _indicesLembretes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS lembretes_veiculo_idx '
      'ON lembretes (veiculo_id, excluido_em, concluido_em)',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS lembretes_origem_unica '
      'ON lembretes (lembrete_origem_id) '
      'WHERE lembrete_origem_id IS NOT NULL AND excluido_em IS NULL',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS notificacoes_lembretes_chave_unica '
      'ON notificacoes_lembretes (escopo_conta, lembrete_id, criterio, estagio)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS notificacoes_lembretes_escopo_idx '
      'ON notificacoes_lembretes (escopo_conta)',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS estado_notificacoes_escopo_opaco_unico '
      'ON estado_notificacoes_escopo (escopo_opaco)',
    );
  }

  /// Índices e gatilhos de integridade do schema 8 (financeiro). Idempotente.
  ///
  /// Não há chaves estrangeiras no banco (nenhuma tabela as usa e a exclusão de
  /// veículos/restauração apaga e reinsere linhas), então a integridade dos
  /// vínculos é garantida por gatilhos `BEFORE INSERT/UPDATE` nas tabelas
  /// filhas: não impedem apagar o pai nem reescrevem dados.
  Future<void> _estruturaFinanceira() async {
    // Unicidade de categoria por escopo e tipo. Índices únicos tratam NULL como
    // distinto, então o escopo local (issuer/subject nulos) tem índice próprio.
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS categorias_financeiras_nome_local '
      'ON categorias_financeiras (tipo, nome_normalizado) '
      'WHERE issuer IS NULL AND subject IS NULL',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS categorias_financeiras_nome_conta '
      'ON categorias_financeiras (issuer, subject, tipo, nome_normalizado) '
      'WHERE issuer IS NOT NULL AND subject IS NOT NULL',
    );
    for (final t in const ['despesas', 'receitas']) {
      await customStatement(
        'CREATE INDEX IF NOT EXISTS ${t}_veiculo_idx '
        'ON $t (veiculo_id, excluido_em, data_hora)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS ${t}_categoria_idx '
        'ON $t (categoria_id) WHERE categoria_id IS NOT NULL',
      );
    }
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS leituras_odometro_despesa_unica '
      'ON leituras_odometro (despesa_id) '
      'WHERE despesa_id IS NOT NULL AND excluido_em IS NULL',
    );

    for (final (tabela, tipo) in const [
      ('despesas', 'despesa'),
      ('receitas', 'receita'),
    ]) {
      final regras =
          "SELECT RAISE(ABORT, '$tabela: veiculo inexistente ou de outro escopo') "
          'WHERE NOT EXISTS (SELECT 1 FROM veiculos v WHERE v.id = NEW.veiculo_id '
          'AND v.issuer IS NEW.issuer AND v.subject IS NEW.subject); '
          "SELECT RAISE(ABORT, '$tabela: categoria inexistente, de outro escopo ou de outro tipo') "
          'WHERE NEW.categoria_id IS NOT NULL AND NOT EXISTS ('
          'SELECT 1 FROM categorias_financeiras c WHERE c.id = NEW.categoria_id '
          "AND c.tipo = '$tipo' AND c.issuer IS NEW.issuer AND c.subject IS NEW.subject);";
      await customStatement(
        'CREATE TRIGGER IF NOT EXISTS ${tabela}_integridade_ins '
        'BEFORE INSERT ON $tabela BEGIN $regras END',
      );
      await customStatement(
        'CREATE TRIGGER IF NOT EXISTS ${tabela}_integridade_upd '
        'BEFORE UPDATE OF veiculo_id, categoria_id, issuer, subject ON $tabela '
        'BEGIN $regras END',
      );
    }

    final regrasLeitura =
        "SELECT RAISE(ABORT, 'leitura: origem despesa exige despesa_id e vice-versa') "
        "WHERE (NEW.origem = 'despesa') <> (NEW.despesa_id IS NOT NULL); "
        "SELECT RAISE(ABORT, 'leitura: despesa inexistente, de outro veiculo ou de outro escopo') "
        'WHERE NEW.despesa_id IS NOT NULL AND NOT EXISTS ('
        'SELECT 1 FROM despesas d WHERE d.id = NEW.despesa_id '
        'AND d.veiculo_id = NEW.veiculo_id '
        'AND d.issuer IS NEW.issuer AND d.subject IS NEW.subject);';
    await customStatement(
      'CREATE TRIGGER IF NOT EXISTS leituras_odometro_despesa_ins '
      'BEFORE INSERT ON leituras_odometro BEGIN $regrasLeitura END',
    );
    await customStatement(
      'CREATE TRIGGER IF NOT EXISTS leituras_odometro_despesa_upd '
      'BEFORE UPDATE OF origem, despesa_id, veiculo_id, issuer, subject '
      'ON leituras_odometro BEGIN $regrasLeitura END',
    );
  }

  Future<void> _indicesPorConta() async {
    await customStatement(
      'CREATE UNIQUE INDEX veiculos_placa_legado '
      'ON veiculos (placa_normalizada) WHERE issuer IS NULL AND subject IS NULL',
    );
    await customStatement(
      'CREATE UNIQUE INDEX veiculos_placa_conta '
      'ON veiculos (issuer, subject, placa_normalizada) WHERE issuer IS NOT NULL AND subject IS NOT NULL',
    );
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await _indicesPorConta();
      await _indicesLembretes();
      await _estruturaFinanceira();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      await transaction(() async {
        if (from < 2) {
          await m.addColumn(veiculos, veiculos.apelido);
          await m.addColumn(veiculos, veiculos.marca);
          await m.addColumn(veiculos, veiculos.modelo);
          await m.addColumn(veiculos, veiculos.ano);
          await m.addColumn(veiculos, veiculos.odometroInicialKm);
          await m.addColumn(veiculos, veiculos.placaNormalizada);
          await customStatement(
            'CREATE UNIQUE INDEX veiculos_placa_normalizada_unica '
            'ON veiculos (placa_normalizada)',
          );
        }
        if (from < 3) {
          await m.addColumn(veiculos, veiculos.issuer);
          await m.addColumn(veiculos, veiculos.subject);
          await customStatement(
            'DROP INDEX IF EXISTS veiculos_placa_normalizada_unica',
          );
          await _indicesPorConta();
        }
        if (from < 4) {
          // Somente acrescenta: nenhum valor existente é reescrito e tipo e
          // combustíveis não são presumidos.
          await m.addColumn(veiculos, veiculos.tipo);
          await m.addColumn(veiculos, veiculos.capacidadeTanqueMl);
          await m.addColumn(veiculos, veiculos.capacidadeGnvMilesimosM3);
          await m.createTable(veiculoCombustiveis);
          await m.createTable(leiturasOdometro);
          await m.createTable(abastecimentos);
          await m.createTable(postos);
          await criarLeiturasIniciais();
        }
        if (from >= 4 && from < 5) {
          // Somente acrescenta, com padrão falso: nenhum abastecimento existente
          // passa a ser tratado como esquecido. Quem vem de versão anterior à 4
          // já recebe a coluna ao criar a tabela acima.
          await m.addColumn(abastecimentos, abastecimentos.esqueceuAnterior);
        }
        if (from >= 4 && from < 6) {
          // Somente acrescenta: a coluna é nula nas leituras existentes. Quem
          // vem de antes da 4 já recebe a coluna ao criar a tabela acima.
          await m.addColumn(leiturasOdometro, leiturasOdometro.manutencaoId);
        }
        if (from < 6) await m.createTable(manutencoes);
        if (from < 7) {
          await m.createTable(lembretes);
          await m.createTable(notificacoesLembretes);
          await m.createTable(estadoNotificacoesEscopo);
          await _indicesLembretes();
        }
        if (from < 8) {
          // Somente acrescenta: nenhuma linha existente é reescrita nem
          // recalculada. Quem vem de antes da 4 já recebe `despesa_id` ao criar
          // `leituras_odometro` com a definição atual.
          if (from >= 4) {
            await m.addColumn(leiturasOdometro, leiturasOdometro.despesaId);
          }
          await m.createTable(categoriasFinanceiras);
          await m.createTable(despesas);
          await m.createTable(receitas);
          await _estruturaFinanceira();
        }
      });
    },
    beforeOpen: (details) async {
      if (details.wasCreated) return;
      // O schema 7 nunca foi publicado: só bases de desenvolvimento podem tê-lo
      // em formato intermediário. A verificação roda sempre; o reparo, apenas
      // quando habilitado explicitamente e a base já estava na versão 7.
      await _verificarSchemaLembretes(
        reparar: repararSchemaIntermediario7 && details.versionBefore == 7,
      );
    },
  );

  /// Colunas do schema 7 que o formato intermediário (dev) pode não ter e que
  /// podem ser acrescentadas sem reescrever dados existentes.
  static const _colunasReparaveis = <String, Set<String>>{
    'lembretes': {'revisao_criterios'},
    'notificacoes_lembretes': {'revisao_criterios'},
  };

  /// Confere TODAS as tabelas do schema 7 de lembretes. Repara de forma
  /// idempotente e transacional apenas as colunas de [_colunasReparaveis]
  /// (quando [reparar]); qualquer outra divergência lança [StateError].
  Future<void> _verificarSchemaLembretes({required bool reparar}) async {
    final tabelas = <TableInfo<Table, dynamic>>[
      lembretes,
      notificacoesLembretes,
      estadoNotificacoesEscopo,
    ];
    Future<Set<String>> colunasDe(String tabela) async {
      final linhas = await customSelect('PRAGMA table_info($tabela)').get();
      return {for (final l in linhas) l.read<String>('name')};
    }

    final faltantes = <String, Set<String>>{};
    for (final tabela in tabelas) {
      final nome = tabela.actualTableName;
      final existentes = await colunasDe(nome);
      if (existentes.isEmpty) {
        throw StateError('Schema 7 inesperado: tabela $nome ausente.');
      }
      final esperadas = {for (final c in tabela.$columns) c.name};
      final falta = esperadas.difference(existentes);
      if (falta.isNotEmpty) faltantes[nome] = falta;
    }
    if (faltantes.isEmpty) return;

    final irreparavel = faltantes.entries.any(
      (e) =>
          !(_colunasReparaveis[e.key] ?? const <String>{}).containsAll(e.value),
    );
    if (!reparar || irreparavel) {
      throw StateError(
        'Schema 7 inesperado (colunas ausentes: $faltantes); '
        'reparo ${reparar ? 'não aplicável' : 'desabilitado neste build'}.',
      );
    }
    await transaction(() async {
      if (faltantes['lembretes']?.contains('revisao_criterios') ?? false) {
        await customStatement(
          'ALTER TABLE lembretes ADD COLUMN revisao_criterios '
          'INTEGER NOT NULL DEFAULT 1',
        );
      }
      if (faltantes['notificacoes_lembretes']?.contains('revisao_criterios') ??
          false) {
        // Nula = linha de formato anterior: tratada como obsoleta e descartada
        // de forma recuperável pela reconciliação.
        await customStatement(
          'ALTER TABLE notificacoes_lembretes ADD COLUMN revisao_criterios '
          'INTEGER',
        );
      }
    });
  }

  /// Cria a leitura inicial de cada veículo que tem odômetro inicial e ainda
  /// não a possui. O id derivado do veículo torna a operação repetível.
  Future<void> criarLeiturasIniciais() => customStatement(
    'INSERT OR IGNORE INTO leituras_odometro '
    '(id, issuer, subject, criado_em, atualizado_em, veiculo_id, data_hora, km, origem) '
    "SELECT 'inicial-' || id, issuer, subject, criado_em, atualizado_em, id, criado_em, "
    "odometro_inicial_km, 'inicial' FROM veiculos WHERE odometro_inicial_km IS NOT NULL",
  );

  /// Insere um veiculo minimo (usado pelos testes de durabilidade) e
  /// devolve o id opaco gerado. Nao representa o contrato de repositorio
  /// completo (FUND-03), que e definido em outro plano.
  Future<String> inserirVeiculo() async {
    final id = gerarIdOpaco();
    await into(veiculos).insert(VeiculosCompanion.insert(id: id));
    return id;
  }

  Future<Veiculo?> buscarVeiculoPorId(String id) {
    return (select(veiculos)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Retorna o identificador local opaco estável para [escopoConta], criando-o
  /// de forma idempotente se ainda não existir. Usado na camada nativa Android
  /// e nos alarmes para evitar expor `issuer`/`subject` fora do banco local.
  Future<String> obterOuCriarEscopoOpacoNotificacoes(String escopoConta) async {
    final existente = await (select(
      estadoNotificacoesEscopo,
    )..where((t) => t.escopoConta.equals(escopoConta))).getSingleOrNull();
    if (existente != null) return existente.escopoOpaco;
    final novoOpaco = 'escopo-${gerarIdOpaco()}';
    await customStatement(
      'INSERT OR IGNORE INTO estado_notificacoes_escopo '
      '(escopo_conta, escopo_opaco, geracao_restauracao, geracao_reconciliada) '
      'VALUES (?, ?, 0, 0)',
      [escopoConta, novoOpaco],
    );
    final salvo = await (select(
      estadoNotificacoesEscopo,
    )..where((t) => t.escopoConta.equals(escopoConta))).getSingle();
    return salvo.escopoOpaco;
  }

  /// Lê o estado transacional de notificações de [escopoConta], garantindo que
  /// o registro (e seu [escopoOpaco]) exista.
  Future<EstadoNotificacoesEscopoLinha> lerEstadoNotificacoesEscopo(
    String escopoConta,
  ) async {
    await obterOuCriarEscopoOpacoNotificacoes(escopoConta);
    return (select(
      estadoNotificacoesEscopo,
    )..where((t) => t.escopoConta.equals(escopoConta))).getSingle();
  }

  /// Registra a necessidade de reconstrução de notificações para [escopoConta]
  /// incrementando `geracao_restauracao` (+1). Deve ser chamado na mesma
  /// transação que confirma a restauração do backup.
  ///
  /// Com [esperada] o incremento é *compare-and-set*: só ocorre se o contador
  /// ainda vale [esperada]; devolve `false` (nada alterado) em qualquer outro
  /// caso, o que a transação de restauração trata como inconsistência.
  Future<bool> registrarRestauracaoPendenteNotificacoes(
    String escopoConta, {
    int? esperada,
  }) async {
    await obterOuCriarEscopoOpacoNotificacoes(escopoConta);
    final afetadas = await customUpdate(
      'UPDATE estado_notificacoes_escopo '
      'SET geracao_restauracao = geracao_restauracao + 1 '
      'WHERE escopo_conta = ?'
      '${esperada == null ? '' : ' AND geracao_restauracao = ?'}',
      variables: [
        Variable.withString(escopoConta),
        if (esperada != null) Variable.withInt(esperada),
      ],
      updates: {estadoNotificacoesEscopo},
    );
    return afetadas == 1;
  }

  /// Marca que a reconstrução pós-restauração até [geracaoAlvo] concluiu
  /// integralmente sem falhas.
  Future<void> confirmarReconstrucaoNotificacoes(
    String escopoConta,
    int geracaoAlvo,
  ) async {
    await customStatement(
      'UPDATE estado_notificacoes_escopo '
      'SET geracao_reconciliada = MAX(geracao_reconciliada, ?) '
      'WHERE escopo_conta = ?',
      [geracaoAlvo, escopoConta],
    );
  }
}
