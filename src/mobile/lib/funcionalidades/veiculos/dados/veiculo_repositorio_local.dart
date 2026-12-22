import 'package:drift/drift.dart'
    show
        Expression,
        GeneratedColumn,
        OrderingTerm,
        TableInfo,
        Table,
        Value,
        Variable;
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../../nucleo/armazenamento/banco_local.dart' hide Veiculo;
import '../dominio/registros.dart';
import '../dominio/veiculo.dart';
import '../dominio/veiculo_repositorio.dart';
import 'registros_locais.dart';

/// Adaptador local do [VeiculoRepositorio] sobre Drift/SQLite.
///
/// Os tipos gerados pelo Drift ficam restritos a este arquivo; o contrato
/// devolve apenas entidades de dominio.
class VeiculoRepositorioLocal implements VeiculoRepositorio {
  VeiculoRepositorioLocal(
    this._banco, {
    this.antesDeMarcarPrincipal,
    this.issuer,
    this.subject,
  }) {
    if ((issuer == null) != (subject == null) ||
        (issuer != null && (issuer!.isEmpty || subject!.isEmpty))) {
      throw ArgumentError('Identidade incompleta');
    }
  }

  final BancoLocal _banco;
  BancoLocal get banco => _banco;
  final String? issuer;
  final String? subject;

  /// Restringe consultas e alterações à identidade deste repositório.
  Expression<bool> escopo($VeiculosTable t) => issuer == null
      ? Expression.and([t.issuer.isNull(), t.subject.isNull()])
      : Expression.and([t.issuer.equals(issuer!), t.subject.equals(subject!)]);

  /// Mesmo escopo de [escopo] para as tabelas ligadas à garagem.
  Expression<bool> escopoDe(
    GeneratedColumn<String> colunaIssuer,
    GeneratedColumn<String> colunaSubject,
  ) => issuer == null
      ? Expression.and([colunaIssuer.isNull(), colunaSubject.isNull()])
      : Expression.and([
          colunaIssuer.equals(issuer!),
          colunaSubject.equals(subject!),
        ]);

  Future<int> contarLegados() async {
    final linhas =
        await (_banco.select(_banco.veiculos)..where(
              (t) => Expression.and([t.issuer.isNull(), t.subject.isNull()]),
            ))
            .get();
    return linhas.length;
  }

  /// Exige confirmação na camada chamadora. Não associa automaticamente dados legados.
  Future<int> vincularLegados({required bool confirmado}) async {
    if (!confirmado || issuer == null || subject == null) {
      throw StateError('Confirmação e identidade são necessárias');
    }
    return _banco.transaction(() async {
      final total =
          await (_banco.update(_banco.veiculos)..where(
                (t) => Expression.and([t.issuer.isNull(), t.subject.isNull()]),
              ))
              .write(
                VeiculosCompanion(
                  issuer: Value(issuer),
                  subject: Value(subject),
                ),
              );
      await _unificarPostosLegados();
      for (final tabela in <TableInfo<Table, Object?>>[
        _banco.veiculoCombustiveis,
        _banco.leiturasOdometro,
        _banco.abastecimentos,
        _banco.postos,
        _banco.manutencoes,
        _banco.lembretes,
      ]) {
        await _banco.customUpdate(
          'UPDATE ${tabela.actualTableName} SET issuer = ?, subject = ? '
          'WHERE issuer IS NULL AND subject IS NULL',
          variables: [Variable(issuer), Variable(subject)],
          updates: {tabela},
        );
      }
      return total;
    });
  }

  /// Posto sem conta com o mesmo nome de um posto da conta passa a apontar para
  /// o da conta, mantendo o nome único no escopo.
  Future<void> _unificarPostosLegados() async {
    final postos = await _banco.select(_banco.postos).get();
    final daConta = {
      for (final p in postos)
        if (p.issuer == issuer && p.subject == subject && p.excluidoEm == null)
          p.nome.toLowerCase(): p.id,
    };
    for (final posto in postos) {
      final destino = daConta[posto.nome.toLowerCase()];
      if (posto.issuer != null || posto.excluidoEm != null || destino == null) {
        continue;
      }
      await (_banco.update(_banco.abastecimentos)
            ..where((t) => t.postoId.equals(posto.id)))
          .write(AbastecimentosCompanion(postoId: Value(destino)));
      await (_banco.update(_banco.postos)..where((t) => t.id.equals(posto.id)))
          .write(PostosCompanion(excluidoEm: Value(DateTime.now())));
    }
  }

  /// Hook para injetar uma falha no meio da transacao de
  /// [definirPrincipal] em testes (ex.: validar rollback). Nao deve ser
  /// usado em codigo de producao.
  @visibleForTesting
  final void Function()? antesDeMarcarPrincipal;

  @override
  Future<String> cadastrar(CadastroVeiculo cadastro) async {
    final id = gerarIdOpaco();
    try {
      await _banco.transaction(() async {
        await _banco
            .into(_banco.veiculos)
            .insert(
              VeiculosCompanion.insert(
                id: id,
                issuer: Value(issuer),
                subject: Value(subject),
                apelido: Value(cadastro.apelido),
                marca: Value(cadastro.marca),
                modelo: Value(cadastro.modelo),
                ano: Value(cadastro.ano),
                odometroInicialKm: Value(cadastro.odometroInicialKm),
                placaNormalizada: Value(cadastro.placaNormalizada),
                tipo: Value(cadastro.tipo?.name),
                capacidadeTanqueMl: Value(cadastro.capacidadeTanqueMl),
                capacidadeGnvMilesimosM3: Value(
                  cadastro.capacidadeGnvMilesimosM3,
                ),
              ),
            );
        await _banco.criarLeiturasIniciais();
        final data = cadastro.dataLeituraInicial;
        if (data != null) {
          // Veículo novo: a inicial é a única leitura, sem o que revalidar.
          await (_banco.update(_banco.leiturasOdometro)
                ..where((t) => t.id.equals('inicial-$id')))
              .write(LeiturasOdometroCompanion(dataHora: Value(data)));
        }
        await _gravarCombustiveis(id, cadastro.combustiveis);
      });
    } catch (e) {
      // Em producao o banco roda num isolate de fundo (drift_flutter); nesse
      // caso o Drift propaga as excecoes do isolate como DriftRemoteException
      // envolvendo a SqliteException real em `remoteCause`. Sem este
      // desembrulho, `e` chega como DriftRemoteException e a checagem abaixo
      // nunca casava, fazendo a duplicidade de placa cair no erro generico.
      final causa = e is DriftRemoteException ? e.remoteCause : e;
      if (causa is SqliteException &&
          causa.extendedResultCode == 2067 &&
          causa.message.contains('placa_normalizada')) {
        throw PlacaDuplicada();
      }
      rethrow;
    }
    return id;
  }

  @override
  Future<void> atualizar(String id, CadastroVeiculo cadastro) async {
    final informouTipo = cadastro.tipo != null;
    try {
      await _banco.transaction(() async {
        final atual =
            await (_banco.select(_banco.veiculos)
                  ..where((t) => Expression.and([t.id.equals(id), escopo(t)])))
                .getSingleOrNull();
        if (atual == null) throw StateError('Veículo não encontrado.');
        await (_banco.update(
          _banco.veiculos,
        )..where((t) => Expression.and([t.id.equals(id), escopo(t)]))).write(
          VeiculosCompanion(
            apelido: Value(cadastro.apelido),
            marca: Value(cadastro.marca),
            modelo: Value(cadastro.modelo),
            ano: Value(cadastro.ano),
            // Depois do cadastro o odômetro só muda por correção; aqui apenas
            // completa registros que nunca o tiveram.
            odometroInicialKm: atual.odometroInicialKm == null
                ? Value(cadastro.odometroInicialKm)
                : const Value.absent(),
            placaNormalizada: Value(cadastro.placaNormalizada),
            tipo: informouTipo
                ? Value(cadastro.tipo!.name)
                : const Value.absent(),
            // Sem tipo informado, só grava o que foi digitado: nunca apaga.
            capacidadeTanqueMl:
                informouTipo || cadastro.capacidadeTanqueMl != null
                ? Value(cadastro.capacidadeTanqueMl)
                : const Value.absent(),
            capacidadeGnvMilesimosM3:
                informouTipo || cadastro.capacidadeGnvMilesimosM3 != null
                ? Value(cadastro.capacidadeGnvMilesimosM3)
                : const Value.absent(),
            atualizadoEm: Value(DateTime.now()),
          ),
        );
        await _banco.criarLeiturasIniciais();
        final data = cadastro.dataLeituraInicial;
        if (data != null) {
          await RegistrosLocais(this).ajustarDataLeituraInicial(id, data);
        }
        await _gravarCombustiveis(id, cadastro.combustiveis);
      });
    } catch (e) {
      final causa = e is DriftRemoteException ? e.remoteCause : e;
      if (causa is SqliteException &&
          causa.extendedResultCode == 2067 &&
          causa.message.contains('placa_normalizada')) {
        throw PlacaDuplicada();
      }
      rethrow;
    }
  }

  /// Retirar um combustível é reversível e não altera abastecimentos antigos.
  Future<void> _gravarCombustiveis(
    String veiculoId,
    Set<Combustivel> escolhidos,
  ) async {
    if (escolhidos.isEmpty) return;
    final tabela = _banco.veiculoCombustiveis;
    final atuais = await (_banco.select(
      tabela,
    )..where((t) => t.veiculoId.equals(veiculoId))).get();
    final agora = DateTime.now();
    for (final linha in atuais) {
      final manter = escolhidos.any((c) => c.name == linha.combustivel);
      if (manter == (linha.excluidoEm == null)) continue;
      await (_banco.update(tabela)..where((t) => t.id.equals(linha.id))).write(
        VeiculoCombustiveisCompanion(
          excluidoEm: Value(manter ? null : agora),
          atualizadoEm: Value(agora),
        ),
      );
    }
    final existentes = {for (final linha in atuais) linha.combustivel};
    for (final combustivel in escolhidos) {
      if (existentes.contains(combustivel.name)) continue;
      await _banco
          .into(tabela)
          .insert(
            VeiculoCombustiveisCompanion.insert(
              id: gerarIdOpaco(),
              issuer: Value(issuer),
              subject: Value(subject),
              veiculoId: veiculoId,
              combustivel: combustivel.name,
            ),
          );
    }
  }

  @override
  Future<void> definirPrincipal(String id) async {
    await _banco.transaction(() async {
      await (_banco.update(_banco.veiculos)
            ..where((t) => Expression.and([t.ativo.equals(true), escopo(t)])))
          .write(const VeiculosCompanion(principal: Value(false)));
      antesDeMarcarPrincipal?.call();
      final alteradas =
          await (_banco.update(_banco.veiculos)..where(
                (t) => Expression.and([
                  t.id.equals(id),
                  t.ativo.equals(true),
                  escopo(t),
                ]),
              ))
              .write(const VeiculosCompanion(principal: Value(true)));
      if (alteradas == 0) throw StateError('Veículo ativo não encontrado.');
    });
  }

  @override
  Future<List<Veiculo>> listarAtivos() => _listar(true);

  @override
  Future<List<Veiculo>> listarInativos() => _listar(false);

  Future<List<Veiculo>> _listar(bool ativo) async {
    final consulta = _banco.select(_banco.veiculos)
      ..where((t) => Expression.and([t.ativo.equals(ativo), escopo(t)]))
      ..orderBy([
        (t) => OrderingTerm.asc(t.apelido),
        (t) => OrderingTerm.asc(t.id),
      ]);
    final linhas = await consulta.get();
    final combustiveis = await (_banco.select(
      _banco.veiculoCombustiveis,
    )..where((t) => t.excluidoEm.isNull())).get();
    final leituras =
        await (_banco.select(_banco.leiturasOdometro)
              ..where((t) => t.excluidoEm.isNull())
              ..orderBy(ordemLeituras()))
            .get();
    final atual = <String, int>{};
    final dataInicial = <String, DateTime>{};
    for (final leitura in leituras) {
      atual.putIfAbsent(leitura.veiculoId, () => leitura.km);
      if (leitura.origem == OrigemLeitura.inicial.name) {
        dataInicial[leitura.veiculoId] = leitura.dataHora;
      }
    }
    return [
      for (final linha in linhas)
        Veiculo(
          id: linha.id,
          ativo: linha.ativo,
          principal: linha.principal,
          apelido: linha.apelido,
          marca: linha.marca,
          modelo: linha.modelo,
          ano: linha.ano,
          odometroInicialKm: linha.odometroInicialKm,
          dataLeituraInicial: dataInicial[linha.id],
          placaNormalizada: linha.placaNormalizada,
          tipo: TipoVeiculo.porNome(linha.tipo),
          combustiveis: {
            for (final c in Combustivel.values)
              if (combustiveis.any(
                (l) => l.veiculoId == linha.id && l.combustivel == c.name,
              ))
                c,
          },
          capacidadeTanqueMl: linha.capacidadeTanqueMl,
          capacidadeGnvMilesimosM3: linha.capacidadeGnvMilesimosM3,
          odometroAtualKm: atual[linha.id] ?? linha.odometroInicialKm,
        ),
    ];
  }

  /// Da mais recente para a mais antiga. No mesmo instante, a gravada depois e
  /// a correção prevalecem.
  List<OrderingTerm Function($LeiturasOdometroTable)> ordemLeituras() => [
    (t) => OrderingTerm.desc(t.dataHora),
    (t) => OrderingTerm.desc(t.criadoEm),
    (t) => OrderingTerm.desc(t.motivoCorrecao.isNotNull()),
    (t) => OrderingTerm.desc(t.km),
  ];

  @override
  Future<void> inativar(String id) async {
    await _banco.transaction(() async {
      final alteradas =
          await (_banco.update(_banco.veiculos)..where(
                (t) => Expression.and([
                  t.id.equals(id),
                  t.ativo.equals(true),
                  escopo(t),
                ]),
              ))
              .write(
                const VeiculosCompanion(
                  ativo: Value(false),
                  principal: Value(false),
                ),
              );
      if (alteradas == 0) throw StateError('Veículo ativo não encontrado.');
    });
  }

  @override
  Future<void> recuperar(String id) async {
    final alteradas =
        await (_banco.update(_banco.veiculos)..where(
              (t) => Expression.and([
                t.id.equals(id),
                t.ativo.equals(false),
                escopo(t),
              ]),
            ))
            .write(
              const VeiculosCompanion(
                ativo: Value(true),
                principal: Value(false),
              ),
            );
    if (alteradas == 0) throw StateError('Veículo inativo não encontrado.');
  }
}
