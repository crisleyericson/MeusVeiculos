import 'package:drift/drift.dart'
    show BooleanExpressionOperators, OrderingTerm, Value;
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../../nucleo/armazenamento/banco_local.dart' hide Veiculo;
import '../../veiculos/dados/registros_locais.dart';
import '../../veiculos/dominio/manutencoes.dart';
import '../../veiculos/dominio/registros.dart';
import '../dominio/lembretes.dart';
import '../dominio/lembretes_regras.dart';

/// Persistência local de lembretes e vencimentos no escopo da garagem aberta.
/// Funciona 100% offline e garante isolamento por veículo e conta.
class LembretesLocais {
  const LembretesLocais(this._registros);

  final RegistrosLocais _registros;

  BancoLocal get _banco => _registros.banco;
  RegistrosLocais get registros => _registros;

  DateTime _segundos(DateTime d) => DateTime.fromMillisecondsSinceEpoch(
    d.millisecondsSinceEpoch ~/ 1000 * 1000,
  );

  Lembrete _paraDominio(LembreteLinha l) => Lembrete(
    id: l.id,
    veiculoId: l.veiculoId,
    criadoEm: l.criadoEm,
    atualizadoEm: l.atualizadoEm,
    titulo: l.titulo,
    observacao: l.observacao,
    dataAlvo: l.dataAlvo,
    horaNotificacaoMinutos: l.horaNotificacaoMinutos,
    odometroAlvoKm: l.odometroAlvoKm,
    antecedenciaDias: l.antecedenciaDias,
    antecedenciaKm: l.antecedenciaKm,
    recorrenciaDias: l.recorrenciaDias,
    recorrenciaMeses: l.recorrenciaMeses,
    recorrenciaKm: l.recorrenciaKm,
    categoriaManutencao: CategoriaManutencao.porNome(l.categoriaManutencao),
    manutencaoOrigemId: l.manutencaoOrigemId,
    manutencaoConclusaoId: l.manutencaoConclusaoId,
    lembreteOrigemId: l.lembreteOrigemId,
    concluidoEm: l.concluidoEm,
    odometroConclusaoKm: l.odometroConclusaoKm,
    notificadoProximoEm: l.notificadoProximoEm,
    notificadoVencidoEm: l.notificadoVencidoEm,
    revisaoCriterios: l.revisaoCriterios,
  );

  Future<void> _exigirManutencaoNoEscopo(
    String veiculoId,
    String manutencaoId,
  ) async {
    final linha =
        await (_banco.select(_banco.manutencoes)..where(
              (t) =>
                  t.id.equals(manutencaoId) &
                  t.veiculoId.equals(veiculoId) &
                  t.excluidoEm.isNull() &
                  _registros.veiculos.escopoDe(t.issuer, t.subject),
            ))
            .getSingleOrNull();
    if (linha == null) {
      throw const RegistroInvalido(
        'A manutenção vinculada não pertence a este veículo ou conta.',
      );
    }
  }

  /// Lembretes ativos (não excluídos e não concluídos) de um veículo.
  Future<List<Lembrete>> listarAtivos(String veiculoId) async {
    final linhas =
        await (_banco.select(_banco.lembretes)
              ..where(
                (t) =>
                    t.veiculoId.equals(veiculoId) &
                    t.excluidoEm.isNull() &
                    t.concluidoEm.isNull() &
                    _registros.veiculos.escopoDe(t.issuer, t.subject),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.criadoEm)]))
            .get();
    return [for (final l in linhas) _paraDominio(l)];
  }

  /// Todos os lembretes ativos de todos os veículos da garagem aberta.
  Future<List<Lembrete>> listarTodosAtivos() async {
    final linhas =
        await (_banco.select(_banco.lembretes)
              ..where(
                (t) =>
                    t.excluidoEm.isNull() &
                    t.concluidoEm.isNull() &
                    _registros.veiculos.escopoDe(t.issuer, t.subject),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.criadoEm)]))
            .get();
    return [for (final l in linhas) _paraDominio(l)];
  }

  /// Histórico de lembretes concluídos de um veículo, do mais recente ao mais antigo.
  Future<List<Lembrete>> listarConcluidos(String veiculoId) async {
    final linhas =
        await (_banco.select(_banco.lembretes)
              ..where(
                (t) =>
                    t.veiculoId.equals(veiculoId) &
                    t.excluidoEm.isNull() &
                    t.concluidoEm.isNotNull() &
                    _registros.veiculos.escopoDe(t.issuer, t.subject),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.concluidoEm),
                (t) => OrderingTerm.desc(t.atualizadoEm),
              ]))
            .get();
    return [for (final l in linhas) _paraDominio(l)];
  }

  /// Lê o lembrete mesmo se excluído logicamente, informando a exclusão.
  Future<({Lembrete lembrete, bool excluido})?> lerVigencia(String id) async {
    final linha =
        await (_banco.select(_banco.lembretes)..where(
              (t) =>
                  t.id.equals(id) &
                  _registros.veiculos.escopoDe(t.issuer, t.subject),
            ))
            .getSingleOrNull();
    if (linha == null) return null;
    return (lembrete: _paraDominio(linha), excluido: linha.excluidoEm != null);
  }

  Future<Lembrete?> buscarPorId(String id) async {
    final linha =
        await (_banco.select(_banco.lembretes)..where(
              (t) =>
                  t.id.equals(id) &
                  t.excluidoEm.isNull() &
                  _registros.veiculos.escopoDe(t.issuer, t.subject),
            ))
            .getSingleOrNull();
    return linha == null ? null : _paraDominio(linha);
  }

  /// Cria ou, com [id], edita um lembrete ativo.
  ///
  /// Qualquer mudança efetiva de critérios incrementa [Lembrete.revisaoCriterios]
  /// na mesma transação (nunca reutiliza valores) e zera os marcadores
  /// `notificado*`. Com [revisaoEsperada], a edição é compare-and-set: falha com
  /// [ConflitoRevisaoLembrete] se a revisão persistida for outra.
  Future<String> salvar(
    String veiculoId,
    DadosLembrete dados, {
    String? id,
    int? revisaoEsperada,
    @visibleForTesting Future<void> Function()? entreLeituraEGravacao,
  }) => _banco.transaction(() async {
    await _registros.exigirVeiculo(veiculoId);
    validarDadosLembrete(dados);
    if (dados.manutencaoOrigemId != null) {
      await _exigirManutencaoNoEscopo(veiculoId, dados.manutencaoOrigemId!);
    }

    final anterior = id == null
        ? null
        : await (_banco.select(_banco.lembretes)..where(
                (t) =>
                    t.id.equals(id) &
                    t.veiculoId.equals(veiculoId) &
                    t.excluidoEm.isNull() &
                    _registros.veiculos.escopoDe(t.issuer, t.subject),
              ))
              .getSingleOrNull();
    if (id != null && anterior == null) {
      throw const RegistroInvalido('Lembrete não encontrado.');
    }
    if (anterior != null && anterior.concluidoEm != null) {
      throw const RegistroInvalido(
        'Lembretes concluídos não podem ser editados.',
      );
    }
    if (anterior != null &&
        revisaoEsperada != null &&
        anterior.revisaoCriterios != revisaoEsperada) {
      throw const ConflitoRevisaoLembrete();
    }

    final agora = _segundos(_registros.agora());
    final registro = id ?? gerarIdOpaco();
    final dataAlvo = dados.dataAlvo == null ? null : dataCivil(dados.dataAlvo!);
    final titulo = dados.titulo.trim();
    final observacao = RegistrosLocais.textoOpcional(dados.observacao);

    final novaAntecedenciaDias = dataAlvo != null
        ? dados.antecedenciaDias
        : null;
    final novaAntecedenciaKm = dados.odometroAlvoKm != null
        ? dados.antecedenciaKm
        : null;
    final mudouCriterios =
        anterior != null && criteriosMudam(_paraDominio(anterior), dados);

    final campos = LembretesCompanion(
      titulo: Value(titulo),
      observacao: Value(observacao),
      dataAlvo: Value(dataAlvo),
      horaNotificacaoMinutos: Value(dados.horaNotificacaoMinutos),
      odometroAlvoKm: Value(dados.odometroAlvoKm),
      antecedenciaDias: Value(novaAntecedenciaDias),
      antecedenciaKm: Value(novaAntecedenciaKm),
      recorrenciaDias: Value(dados.recorrenciaDias),
      recorrenciaMeses: Value(dados.recorrenciaMeses),
      recorrenciaKm: Value(dados.recorrenciaKm),
      categoriaManutencao: Value(dados.categoriaManutencao?.name),
      manutencaoOrigemId: Value(dados.manutencaoOrigemId),
      atualizadoEm: Value(agora),
      notificadoProximoEm: mudouCriterios
          ? const Value(null)
          : const Value.absent(),
      notificadoVencidoEm: mudouCriterios
          ? const Value(null)
          : const Value.absent(),
      revisaoCriterios: mudouCriterios
          ? Value(anterior.revisaoCriterios + 1)
          : const Value.absent(),
    );

    if (id == null) {
      await _banco
          .into(_banco.lembretes)
          .insert(
            campos.copyWith(
              id: Value(registro),
              veiculoId: Value(veiculoId),
              issuer: Value(_registros.veiculos.issuer),
              subject: Value(_registros.veiculos.subject),
              criadoEm: Value(agora),
            ),
          );
    } else {
      await entreLeituraEGravacao?.call();
      // Compare-and-set: revisão, ativação (não excluído/concluído) e escopo.
      final alteradas =
          await (_banco.update(_banco.lembretes)..where(
                (t) =>
                    t.id.equals(id) &
                    t.revisaoCriterios.equals(anterior!.revisaoCriterios) &
                    t.excluidoEm.isNull() &
                    t.concluidoEm.isNull() &
                    _registros.veiculos.escopoDe(t.issuer, t.subject),
              ))
              .write(campos);
      if (alteradas != 1) throw const ConflitoRevisaoLembrete();
    }
    return registro;
  });

  /// Conclui um lembrete e, se recorrente, cria o próximo atomicamente na
  /// mesma transação, prevenindo geração duplicada (L2).
  ///
  /// Com [revisaoEsperada], a conclusão é compare-and-set: a revisão persistida
  /// precisa coincidir na leitura E no UPDATE (que também exige o lembrete ativo,
  /// não concluído, e o escopo vigente); caso contrário lança
  /// [ConflitoRevisaoLembrete] sem alterar nada nem criar sucessor.
  Future<({Lembrete concluido, Lembrete? proximo})> concluir(
    String id,
    DadosConclusaoLembrete dados, {
    int? revisaoEsperada,
    @visibleForTesting Future<void> Function()? entreLeituraEGravacao,
    @visibleForTesting void Function()? antesDeInserirProximo,
  }) => _banco.transaction(() async {
    final linha =
        await (_banco.select(_banco.lembretes)..where(
              (t) =>
                  t.id.equals(id) &
                  t.excluidoEm.isNull() &
                  _registros.veiculos.escopoDe(t.issuer, t.subject),
            ))
            .getSingleOrNull();
    if (linha == null) {
      throw const RegistroInvalido('Lembrete não encontrado.');
    }
    if (revisaoEsperada != null && linha.revisaoCriterios != revisaoEsperada) {
      throw const ConflitoRevisaoLembrete();
    }

    // Idempotência: se já foi concluído, não gera sucessor duplicado.
    if (linha.concluidoEm != null) {
      final sucessor =
          await (_banco.select(_banco.lembretes)..where(
                (t) =>
                    t.lembreteOrigemId.equals(id) &
                    t.excluidoEm.isNull() &
                    _registros.veiculos.escopoDe(t.issuer, t.subject),
              ))
              .getSingleOrNull();
      return (
        concluido: _paraDominio(linha),
        proximo: sucessor == null ? null : _paraDominio(sucessor),
      );
    }

    if (dados.manutencaoConclusaoId != null) {
      await _exigirManutencaoNoEscopo(
        linha.veiculoId,
        dados.manutencaoConclusaoId!,
      );
    }
    if (dados.odometroConclusaoKm != null && dados.odometroConclusaoKm! < 0) {
      throw const RegistroInvalido(
        'A quilometragem da conclusão não pode ser negativa.',
      );
    }

    final original = _paraDominio(linha);
    final proximoDados = calcularProximoVencimento(original, dados);

    final agora = _segundos(_registros.agora());
    final dataConclusao = _segundos(dados.dataConclusao);

    await entreLeituraEGravacao?.call();
    final concluidas =
        await (_banco.update(_banco.lembretes)..where(
              (t) =>
                  t.id.equals(id) &
                  t.revisaoCriterios.equals(linha.revisaoCriterios) &
                  t.excluidoEm.isNull() &
                  t.concluidoEm.isNull() &
                  _registros.veiculos.escopoDe(t.issuer, t.subject),
            ))
            .write(
              LembretesCompanion(
                concluidoEm: Value(dataConclusao),
                odometroConclusaoKm: Value(dados.odometroConclusaoKm),
                manutencaoConclusaoId: Value(
                  dados.manutencaoConclusaoId ?? linha.manutencaoConclusaoId,
                ),
                atualizadoEm: Value(agora),
                revisaoCriterios: Value(linha.revisaoCriterios + 1),
              ),
            );
    if (concluidas != 1) throw const ConflitoRevisaoLembrete();

    Lembrete? proximoCriado;
    if (proximoDados != null) {
      final jaExiste =
          await (_banco.select(_banco.lembretes)..where(
                (t) =>
                    t.lembreteOrigemId.equals(id) &
                    t.excluidoEm.isNull() &
                    _registros.veiculos.escopoDe(t.issuer, t.subject),
              ))
              .getSingleOrNull();
      if (jaExiste != null) {
        proximoCriado = _paraDominio(jaExiste);
      } else {
        antesDeInserirProximo?.call();
        final novoId = gerarIdOpaco();
        final novoDataAlvo = proximoDados.dataAlvo == null
            ? null
            : dataCivil(proximoDados.dataAlvo!);
        await _banco
            .into(_banco.lembretes)
            .insert(
              LembretesCompanion(
                id: Value(novoId),
                issuer: Value(_registros.veiculos.issuer),
                subject: Value(_registros.veiculos.subject),
                criadoEm: Value(agora),
                atualizadoEm: Value(agora),
                veiculoId: Value(linha.veiculoId),
                titulo: Value(proximoDados.titulo),
                observacao: Value(proximoDados.observacao),
                dataAlvo: Value(novoDataAlvo),
                horaNotificacaoMinutos: Value(
                  proximoDados.horaNotificacaoMinutos,
                ),
                odometroAlvoKm: Value(proximoDados.odometroAlvoKm),
                antecedenciaDias: Value(proximoDados.antecedenciaDias),
                antecedenciaKm: Value(proximoDados.antecedenciaKm),
                recorrenciaDias: Value(proximoDados.recorrenciaDias),
                recorrenciaMeses: Value(proximoDados.recorrenciaMeses),
                recorrenciaKm: Value(proximoDados.recorrenciaKm),
                categoriaManutencao: Value(
                  proximoDados.categoriaManutencao?.name,
                ),
                lembreteOrigemId: Value(id),
              ),
            );
        final inserido = await (_banco.select(
          _banco.lembretes,
        )..where((t) => t.id.equals(novoId))).getSingle();
        proximoCriado = _paraDominio(inserido);
      }
    }

    final atualizado = await (_banco.select(
      _banco.lembretes,
    )..where((t) => t.id.equals(id))).getSingle();
    return (concluido: _paraDominio(atualizado), proximo: proximoCriado);
  });

  /// Associa uma manutenção recém-registrada à conclusão de um lembrete (L4).
  Future<void> vincularManutencaoConclusao(
    String lembreteId,
    String manutencaoId,
  ) => _banco.transaction(() async {
    final linha =
        await (_banco.select(_banco.lembretes)..where(
              (t) =>
                  t.id.equals(lembreteId) &
                  t.excluidoEm.isNull() &
                  _registros.veiculos.escopoDe(t.issuer, t.subject),
            ))
            .getSingleOrNull();
    if (linha == null) {
      throw const RegistroInvalido('Lembrete não encontrado.');
    }
    await _exigirManutencaoNoEscopo(linha.veiculoId, manutencaoId);
    // Metadado descritivo (não altera vigência/revisão); ainda assim só grava
    // com o lembrete não excluído e no escopo vigente.
    await (_banco.update(_banco.lembretes)..where(
          (t) =>
              t.id.equals(lembreteId) &
              t.excluidoEm.isNull() &
              _registros.veiculos.escopoDe(t.issuer, t.subject),
        ))
        .write(
          LembretesCompanion(
            manutencaoConclusaoId: Value(manutencaoId),
            atualizadoEm: Value(_segundos(_registros.agora())),
          ),
        );
  });

  /// Exclusão lógica. Com [revisaoEsperada] é compare-and-set (revisão, estado
  /// não excluído e escopo no UPDATE); divergência lança [ConflitoRevisaoLembrete].
  Future<void> excluir(
    String id, {
    int? revisaoEsperada,
    @visibleForTesting Future<void> Function()? entreLeituraEGravacao,
  }) => _banco.transaction(() async {
    final linha =
        await (_banco.select(_banco.lembretes)..where(
              (t) =>
                  t.id.equals(id) &
                  t.excluidoEm.isNull() &
                  _registros.veiculos.escopoDe(t.issuer, t.subject),
            ))
            .getSingleOrNull();
    if (linha == null) return;
    if (revisaoEsperada != null && linha.revisaoCriterios != revisaoEsperada) {
      throw const ConflitoRevisaoLembrete();
    }
    final agora = _segundos(_registros.agora());
    await entreLeituraEGravacao?.call();
    final excluidas =
        await (_banco.update(_banco.lembretes)..where(
              (t) =>
                  t.id.equals(id) &
                  t.revisaoCriterios.equals(linha.revisaoCriterios) &
                  t.excluidoEm.isNull() &
                  _registros.veiculos.escopoDe(t.issuer, t.subject),
            ))
            .write(
              LembretesCompanion(
                excluidoEm: Value(agora),
                atualizadoEm: Value(agora),
                revisaoCriterios: Value(linha.revisaoCriterios + 1),
              ),
            );
    if (excluidas != 1) throw const ConflitoRevisaoLembrete();
  });

  /// Reativa um lembrete excluído (vigência nova). Com [revisaoEsperada] é
  /// compare-and-set (revisão, estado excluído e escopo no UPDATE).
  Future<void> desfazerExclusao(
    String id, {
    int? revisaoEsperada,
    @visibleForTesting Future<void> Function()? entreLeituraEGravacao,
  }) => _banco.transaction(() async {
    final linha =
        await (_banco.select(_banco.lembretes)..where(
              (t) =>
                  t.id.equals(id) &
                  t.excluidoEm.isNotNull() &
                  _registros.veiculos.escopoDe(t.issuer, t.subject),
            ))
            .getSingleOrNull();
    if (linha == null) return;
    if (revisaoEsperada != null && linha.revisaoCriterios != revisaoEsperada) {
      throw const ConflitoRevisaoLembrete();
    }
    if (linha.lembreteOrigemId != null) {
      final duplicado =
          await (_banco.select(_banco.lembretes)..where(
                (t) =>
                    t.lembreteOrigemId.equals(linha.lembreteOrigemId!) &
                    t.excluidoEm.isNull() &
                    _registros.veiculos.escopoDe(t.issuer, t.subject),
              ))
              .getSingleOrNull();
      if (duplicado != null) {
        throw const RegistroInvalido(
          'Já existe um próximo lembrete ativo para esta recorrência.',
        );
      }
    }
    await entreLeituraEGravacao?.call();
    final reativadas =
        await (_banco.update(_banco.lembretes)..where(
              (t) =>
                  t.id.equals(id) &
                  t.revisaoCriterios.equals(linha.revisaoCriterios) &
                  t.excluidoEm.isNotNull() &
                  _registros.veiculos.escopoDe(t.issuer, t.subject),
            ))
            .write(
              LembretesCompanion(
                excluidoEm: const Value(null),
                atualizadoEm: Value(_segundos(_registros.agora())),
                // Reativação abre uma vigência nova: entregas anteriores não
                // revalidam.
                revisaoCriterios: Value(linha.revisaoCriterios + 1),
              ),
            );
    if (reativadas != 1) throw const ConflitoRevisaoLembrete();
  });

  /// Registra marcadores anti-duplicidade de notificações por odômetro (L3).
  ///
  /// Atualização condicional: só grava se o lembrete continuar ativo (não
  /// excluído nem concluído), no escopo vigente e na [revisao] informada.
  /// Retorna `false` (nada gravado) se qualquer condição deixou de valer.
  Future<bool> marcarNotificado(
    String id, {
    required int revisao,
    DateTime? proximoEm,
    DateTime? vencidoEm,
  }) async {
    if (proximoEm == null && vencidoEm == null) return false;
    final alteradas =
        await (_banco.update(_banco.lembretes)..where(
              (t) =>
                  t.id.equals(id) &
                  t.revisaoCriterios.equals(revisao) &
                  t.excluidoEm.isNull() &
                  t.concluidoEm.isNull() &
                  _registros.veiculos.escopoDe(t.issuer, t.subject),
            ))
            .write(
              LembretesCompanion(
                notificadoProximoEm: proximoEm != null
                    ? Value(_segundos(proximoEm))
                    : const Value.absent(),
                notificadoVencidoEm: vencidoEm != null
                    ? Value(_segundos(vencidoEm))
                    : const Value.absent(),
              ),
            );
    return alteradas == 1;
  }
}

/// Indica se [novos] altera os critérios de notificação (data, hora, km alvo e
/// antecedências efetivas) de [anterior]. Fonte única usada pela persistência e
/// pelo protocolo central: edições de título/observação não alteram critérios.
bool criteriosMudam(Lembrete anterior, DadosLembrete novos) {
  final dataAlvo = novos.dataAlvo == null ? null : dataCivil(novos.dataAlvo!);
  final antecedenciaDias = dataAlvo != null ? novos.antecedenciaDias : null;
  final antecedenciaKm = novos.odometroAlvoKm != null
      ? novos.antecedenciaKm
      : null;
  return anterior.dataAlvo != dataAlvo ||
      anterior.horaNotificacaoMinutos != novos.horaNotificacaoMinutos ||
      anterior.antecedenciaDias != antecedenciaDias ||
      anterior.odometroAlvoKm != novos.odometroAlvoKm ||
      anterior.antecedenciaKm != antecedenciaKm;
}

/// A revisão persistida do lembrete (ou sua ativação) mudou entre a leitura e a
/// gravação: a operação não foi aplicada e deve ser reavaliada.
class ConflitoRevisaoLembrete implements Exception {
  const ConflitoRevisaoLembrete();
  @override
  String toString() => 'ConflitoRevisaoLembrete';
}
