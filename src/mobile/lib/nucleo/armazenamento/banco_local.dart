import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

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
  ],
)
class BancoLocal extends _$BancoLocal {
  BancoLocal() : super(_abrirConexaoLocal());

  BancoLocal.comExecutor(super.executor);

  @override
  int get schemaVersion => 7;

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
      });
    },
  );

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
  Future<String> obterOuCriarEscopoOpacoNotificacoes(
    String escopoConta,
  ) async {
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
  /// incrementando `geracao_restauracao`. Deve ser chamado na mesma transação
  /// que confirma a restauração do backup.
  Future<void> registrarRestauracaoPendenteNotificacoes(
    String escopoConta,
  ) async {
    await obterOuCriarEscopoOpacoNotificacoes(escopoConta);
    await customStatement(
      'UPDATE estado_notificacoes_escopo '
      'SET geracao_restauracao = geracao_restauracao + 1 '
      'WHERE escopo_conta = ?',
      [escopoConta],
    );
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
