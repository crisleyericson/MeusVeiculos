import 'package:drift/drift.dart'
    show BooleanExpressionOperators, OrderingTerm, Value;

import '../../../nucleo/armazenamento/banco_local.dart' hide Veiculo;
import '../dominio/registros.dart';
import 'veiculo_repositorio_local.dart';

/// Odômetro, abastecimentos e postos da garagem aberta, no mesmo escopo do
/// repositório de veículos. Funciona sem rede e sem conta.
class RegistrosLocais {
  RegistrosLocais(
    this._veiculos, {
    DateTime Function()? agora,
    this.aoMudarOdometro,
  }) : _agora = agora ?? DateTime.now;

  final VeiculoRepositorioLocal _veiculos;
  final DateTime Function() _agora;
  final Future<void> Function(String veiculoId)? aoMudarOdometro;

  Future<void> notificarOdometroAlterado(String veiculoId) async {
    try {
      await aoMudarOdometro?.call(veiculoId);
    } catch (_) {
      // Falha de notificação nunca reverte ou interrompe a persistência local.
    }
  }

  BancoLocal get _banco => _veiculos.banco;

  /// Acesso para os módulos que compartilham a regra de odômetro.
  BancoLocal get banco => _banco;
  VeiculoRepositorioLocal get veiculos => _veiculos;
  DateTime agora() => _agora();

  Future<void> exigirVeiculo(String id) async {
    final linha = await (_banco.select(
      _banco.veiculos,
    )..where((t) => t.id.equals(id) & _veiculos.escopo(t))).getSingleOrNull();
    if (linha == null) throw const RegistroInvalido('Veículo não encontrado.');
  }

  /// O banco guarda segundos.
  DateTime normalizarDataHora(DateTime data) {
    if (data.isAfter(_agora().add(const Duration(minutes: 1)))) {
      throw const RegistroInvalido('A data não pode ser futura.');
    }
    return DateTime.fromMillisecondsSinceEpoch(
      data.millisecondsSinceEpoch ~/ 1000 * 1000,
    );
  }

  static String? textoOpcional(String? texto) {
    final valor = texto?.trim() ?? '';
    return valor.isEmpty ? null : valor;
  }

  // Odômetro

  Future<List<LeituraLinha>> _leituras(String veiculoId) =>
      (_banco.select(_banco.leiturasOdometro)
            ..where(
              (t) =>
                  t.veiculoId.equals(veiculoId) &
                  t.excluidoEm.isNull() &
                  _veiculos.escopoDe(t.issuer, t.subject),
            )
            ..orderBy(_veiculos.ordemLeituras()))
          .get();

  /// Leitura de odômetro mais recente do veículo no escopo da conta aberta,
  /// com ordenação canônica e `LIMIT 1`.
  Future<int?> odometroAtual(String veiculoId) async {
    final linha =
        await (_banco.select(_banco.leiturasOdometro)
              ..where(
                (t) =>
                    t.veiculoId.equals(veiculoId) &
                    t.excluidoEm.isNull() &
                    _veiculos.escopoDe(t.issuer, t.subject),
              )
              ..orderBy(_veiculos.ordemLeituras())
              ..limit(1))
            .getSingleOrNull();
    return linha?.km;
  }

  /// Da mais recente para a mais antiga.
  Future<List<Leitura>> listarLeituras(String veiculoId) async => [
    for (final l in await _leituras(veiculoId))
      Leitura(
        id: l.id,
        dataHora: l.dataHora,
        km: l.km,
        origem: OrigemLeitura.values.byName(l.origem),
        motivoCorrecao: l.motivoCorrecao,
        observacao: l.observacao,
      ),
  ];

  /// Sem correção, a leitura fica entre a anterior e a posterior (D1, D2).
  Future<void> validarLeitura(
    String veiculoId,
    int km,
    DateTime dataHora, {
    String? motivoCorrecao,
    String? ignorarId,
  }) async {
    if (km < 0) throw const RegistroInvalido('Informe um odômetro válido.');
    if (motivoCorrecao != null) return;
    final recusa = avaliarLeitura(
      await listarLeituras(veiculoId),
      km,
      dataHora,
      ignorarId: ignorarId,
    );
    if (recusa != null) throw recusa;
  }

  /// Reavalia na sequência uma leitura que volta a valer (desfazer exclusão).
  /// Uma correção original continua sendo correção; nada é convertido.
  Future<void> validarLeituraRestaurada(LeituraLinha l) => validarLeitura(
    l.veiculoId,
    l.km,
    l.dataHora,
    motivoCorrecao: l.motivoCorrecao,
    ignorarId: l.id,
  );

  /// Altera só a data da leitura inicial, que é independente do cadastro do
  /// veículo. A sequência é revalidada e nenhuma outra leitura é tocada.
  Future<void> ajustarDataLeituraInicial(String veiculoId, DateTime dataHora) =>
      _banco.transaction(() async {
        await exigirVeiculo(veiculoId);
        final data = normalizarDataHora(dataHora);
        final inicial = (await listarLeituras(veiculoId))
            .where((l) => l.origem == OrigemLeitura.inicial)
            .firstOrNull;
        if (inicial == null) {
          throw const RegistroInvalido('O veículo não tem leitura inicial.');
        }
        await validarLeitura(
          veiculoId,
          inicial.km,
          data,
          motivoCorrecao: inicial.motivoCorrecao,
          ignorarId: inicial.id,
        );
        await (_banco.update(
          _banco.leiturasOdometro,
        )..where((t) => t.id.equals(inicial.id))).write(
          LeiturasOdometroCompanion(
            dataHora: Value(data),
            atualizadoEm: Value(_agora()),
          ),
        );
      });

  Future<void> registrarLeitura(
    String veiculoId, {
    required int km,
    required DateTime dataHora,
    String? motivoCorrecao,
    String? observacao,
  }) async {
    await _banco.transaction(() async {
      await exigirVeiculo(veiculoId);
      final data = normalizarDataHora(dataHora);
      final motivo = textoOpcional(motivoCorrecao);
      await validarLeitura(veiculoId, km, data, motivoCorrecao: motivo);
      await _banco
          .into(_banco.leiturasOdometro)
          .insert(
            LeiturasOdometroCompanion.insert(
              id: gerarIdOpaco(),
              issuer: Value(_veiculos.issuer),
              subject: Value(_veiculos.subject),
              veiculoId: veiculoId,
              dataHora: data,
              km: km,
              origem: OrigemLeitura.avulsa.name,
              motivoCorrecao: Value(motivo),
              observacao: Value(textoOpcional(observacao)),
            ),
          );
    });
    await notificarOdometroAlterado(veiculoId);
  }

  /// Cria ou atualiza a leitura de odômetro gerada por um lançamento (mesma
  /// transação do chamador). Não valida a sequência: use [validarLeitura].
  Future<void> gravarLeituraVinculada(
    LeituraLinha? atual, {
    required String veiculoId,
    required DateTime data,
    required int km,
    required String? motivo,
    required DateTime agora,
    required OrigemLeitura origem,
    String? abastecimentoId,
    String? manutencaoId,
    String? despesaId,
  }) async {
    final valores = LeiturasOdometroCompanion(
      dataHora: Value(data),
      km: Value(km),
      motivoCorrecao: Value(motivo),
      atualizadoEm: Value(agora),
    );
    if (atual == null) {
      await _banco
          .into(_banco.leiturasOdometro)
          .insert(
            valores.copyWith(
              id: Value(gerarIdOpaco()),
              veiculoId: Value(veiculoId),
              issuer: Value(_veiculos.issuer),
              subject: Value(_veiculos.subject),
              origem: Value(origem.name),
              abastecimentoId: Value(abastecimentoId),
              manutencaoId: Value(manutencaoId),
              despesaId: Value(despesaId),
            ),
          );
    } else {
      await (_banco.update(
        _banco.leiturasOdometro,
      )..where((t) => t.id.equals(atual.id))).write(valores);
    }
  }

  // Abastecimentos

  /// Do mais recente para o mais antigo, sem os excluídos.
  Future<List<Abastecimento>> listarAbastecimentos(String veiculoId) async {
    final linhas =
        await (_banco.select(_banco.abastecimentos)
              ..where(
                (t) =>
                    t.veiculoId.equals(veiculoId) &
                    t.excluidoEm.isNull() &
                    _veiculos.escopoDe(t.issuer, t.subject),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.dataHora),
                (t) => OrderingTerm.desc(t.criadoEm),
              ]))
            .get();
    final postos = {
      for (final p in await _banco.select(_banco.postos).get()) p.id: p.nome,
    };
    final leituras = {
      for (final l in await _leituras(veiculoId))
        if (l.abastecimentoId != null) l.abastecimentoId!: l,
    };
    return [
      for (final a in linhas)
        Abastecimento(
          id: a.id,
          veiculoId: a.veiculoId,
          dataHora: a.dataHora,
          km: leituras[a.id]?.km ?? 0,
          combustivel: Combustivel.values.byName(a.combustivel),
          quantidadeMilesimos: a.quantidadeMilesimos,
          precoMilesimos: a.precoMilesimos,
          totalCentavos: a.totalCentavos,
          tanqueCheio: a.tanqueCheio,
          esqueceuAnterior: a.esqueceuAnterior,
          postoId: a.postoId,
          posto: postos[a.postoId],
          observacao: a.observacao,
          motivoCorrecao: leituras[a.id]?.motivoCorrecao,
        ),
    ];
  }

  /// Cria ou, com [id], edita o abastecimento e a leitura que ele gera.
  Future<String> salvarAbastecimento(
    String veiculoId,
    DadosAbastecimento dados, {
    String? id,
    bool confirmouDuplicidade = false,
  }) => _banco
      .transaction(() async {
        await exigirVeiculo(veiculoId);
        final data = normalizarDataHora(dados.dataHora);
        if (dados.quantidadeMilesimos <= 0 ||
            dados.precoMilesimos <= 0 ||
            dados.totalCentavos <= 0) {
          throw const RegistroInvalido('Informe quantidade, preço e total.');
        }
        final tabela = _banco.abastecimentos;
        final anterior = id == null
            ? null
            : await (_banco.select(tabela)..where(
                    (t) =>
                        t.id.equals(id) &
                        t.veiculoId.equals(veiculoId) &
                        t.excluidoEm.isNull() &
                        _veiculos.escopoDe(t.issuer, t.subject),
                  ))
                  .getSingleOrNull();
        if (id != null && anterior == null) {
          throw const RegistroInvalido('Abastecimento não encontrado.');
        }
        if (anterior?.combustivel != dados.combustivel.name) {
          final compativeis =
              await (_banco.select(_banco.veiculoCombustiveis)..where(
                    (t) =>
                        t.veiculoId.equals(veiculoId) &
                        t.combustivel.equals(dados.combustivel.name) &
                        t.excluidoEm.isNull(),
                  ))
                  .get();
          if (compativeis.isEmpty) {
            throw const RegistroInvalido('Combustível não compatível.');
          }
        }

        final leitura = id == null
            ? null
            : await (_banco.select(
                _banco.leiturasOdometro,
              )..where((t) => t.abastecimentoId.equals(id))).getSingleOrNull();
        final motivo = textoOpcional(dados.motivoCorrecao);

        // Editar outro campo não reavalia a duplicidade de um registro já aceito.
        final chaveMudou =
            anterior == null ||
            leitura?.km != dados.km ||
            anterior.combustivel != dados.combustivel.name ||
            anterior.totalCentavos != dados.totalCentavos ||
            inicioDoDia(anterior.dataHora) != inicioDoDia(data);
        if (!confirmouDuplicidade && chaveMudou) {
          final igual = (await listarAbastecimentos(veiculoId))
              .where(
                (a) =>
                    a.id != id &&
                    a.km == dados.km &&
                    a.combustivel == dados.combustivel &&
                    a.totalCentavos == dados.totalCentavos &&
                    inicioDoDia(a.dataHora) == inicioDoDia(data),
              )
              .firstOrNull;
          if (igual != null) throw PossivelDuplicidade(igual);
        }
        // Editar outro campo não reavalia uma leitura já aceita.
        if (leitura == null ||
            leitura.km != dados.km ||
            leitura.dataHora != data) {
          await validarLeitura(
            veiculoId,
            dados.km,
            data,
            motivoCorrecao: motivo,
            ignorarId: leitura?.id,
          );
        }

        final registro = id ?? gerarIdOpaco();
        final agora = _agora();
        final valores = AbastecimentosCompanion(
          dataHora: Value(data),
          combustivel: Value(dados.combustivel.name),
          quantidadeMilesimos: Value(dados.quantidadeMilesimos),
          precoMilesimos: Value(dados.precoMilesimos),
          totalCentavos: Value(dados.totalCentavos),
          tanqueCheio: Value(dados.tanqueCheio),
          esqueceuAnterior: Value(dados.esqueceuAnterior),
          postoId: Value(dados.postoId),
          observacao: Value(textoOpcional(dados.observacao)),
          atualizadoEm: Value(agora),
        );
        if (id == null) {
          await _banco
              .into(tabela)
              .insert(
                valores.copyWith(
                  id: Value(registro),
                  veiculoId: Value(veiculoId),
                  issuer: Value(_veiculos.issuer),
                  subject: Value(_veiculos.subject),
                ),
              );
        } else {
          await (_banco.update(
            tabela,
          )..where((t) => t.id.equals(id))).write(valores);
        }

        await gravarLeituraVinculada(
          leitura,
          veiculoId: veiculoId,
          data: data,
          km: dados.km,
          motivo: motivo,
          agora: agora,
          origem: OrigemLeitura.abastecimento,
          abastecimentoId: registro,
        );
        return registro;
      })
      .then((registro) async {
        await notificarOdometroAlterado(veiculoId);
        return registro;
      });

  Future<void> excluirAbastecimento(String id) => _marcarExclusao(id, _agora());

  Future<void> desfazerExclusao(String id) => _marcarExclusao(id, null);

  /// Exclusão reversível: o lançamento e a leitura saem e voltam juntos.
  Future<void> _marcarExclusao(String id, DateTime? quando) async {
    final veiculoId = await _banco.transaction(() async {
      final atual =
          await (_banco.select(_banco.abastecimentos)..where(
                (t) =>
                    t.id.equals(id) & _veiculos.escopoDe(t.issuer, t.subject),
              ))
              .getSingleOrNull();
      if (atual == null) {
        throw const RegistroInvalido('Abastecimento não encontrado.');
      }
      await (_banco.update(_banco.abastecimentos)..where(
            (t) => t.id.equals(id) & _veiculos.escopoDe(t.issuer, t.subject),
          ))
          .write(
            AbastecimentosCompanion(
              excluidoEm: Value(quando),
              atualizadoEm: Value(_agora()),
            ),
          );
      await (_banco.update(
        _banco.leiturasOdometro,
      )..where((t) => t.abastecimentoId.equals(id))).write(
        LeiturasOdometroCompanion(
          excluidoEm: Value(quando),
          atualizadoEm: Value(_agora()),
        ),
      );
      if (quando == null) {
        // Conflito desfaz a transação: o lançamento continua excluído.
        final leitura = await (_banco.select(
          _banco.leiturasOdometro,
        )..where((t) => t.abastecimentoId.equals(id))).getSingleOrNull();
        if (leitura == null) {
          throw const RegistroInvalido(
            'Abastecimento sem leitura de odômetro vinculada.',
          );
        }
        await validarLeituraRestaurada(leitura);
      }
      return atual.veiculoId;
    });
    await notificarOdometroAlterado(veiculoId);
  }

  // Postos

  Future<List<PostoLinha>> _postos() =>
      (_banco.select(_banco.postos)..where(
            (t) =>
                t.excluidoEm.isNull() & _veiculos.escopoDe(t.issuer, t.subject),
          ))
          .get();

  static Posto _posto(PostoLinha p) =>
      Posto(id: p.id, nome: p.nome, bandeira: p.bandeira, cidade: p.cidade);

  /// Somente os ativos, em ordem alfabética.
  Future<List<Posto>> listarPostos() async => [
    for (final p in await _postos())
      if (p.ativo) _posto(p),
  ]..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));

  Future<String> salvarPosto({
    String? id,
    required String nome,
    String? bandeira,
    String? cidade,
  }) => _banco.transaction(() async {
    final limpo = nome.trim();
    if (limpo.isEmpty) {
      throw const RegistroInvalido('Informe o nome do posto.');
    }
    final repetido = (await _postos())
        .where((p) => p.id != id && p.nome.toLowerCase() == limpo.toLowerCase())
        .firstOrNull;
    if (repetido != null) {
      // Cadastrar de novo um posto inativado o reativa, sem duplicar o nome.
      if (id == null && !repetido.ativo) {
        await (_banco.update(
          _banco.postos,
        )..where((t) => t.id.equals(repetido.id))).write(
          PostosCompanion(
            ativo: const Value(true),
            bandeira: Value(textoOpcional(bandeira) ?? repetido.bandeira),
            cidade: Value(textoOpcional(cidade) ?? repetido.cidade),
            atualizadoEm: Value(_agora()),
          ),
        );
        return repetido.id;
      }
      throw PostoDuplicado(_posto(repetido));
    }
    final valores = PostosCompanion(
      nome: Value(limpo),
      bandeira: Value(textoOpcional(bandeira)),
      cidade: Value(textoOpcional(cidade)),
      atualizadoEm: Value(_agora()),
    );
    if (id == null) {
      final novo = gerarIdOpaco();
      await _banco
          .into(_banco.postos)
          .insert(
            valores.copyWith(
              id: Value(novo),
              issuer: Value(_veiculos.issuer),
              subject: Value(_veiculos.subject),
            ),
          );
      return novo;
    }
    final alteradas =
        await (_banco.update(_banco.postos)..where(
              (t) => t.id.equals(id) & _veiculos.escopoDe(t.issuer, t.subject),
            ))
            .write(valores);
    if (alteradas == 0) throw const RegistroInvalido('Posto não encontrado.');
    return id;
  });

  /// Posto em uso (mesmo por lançamento excluído) é inativado, não apagado.
  Future<void> removerPosto(String id) => _banco.transaction(() async {
    final emUso = await (_banco.select(
      _banco.abastecimentos,
    )..where((t) => t.postoId.equals(id))).get();
    await (_banco.update(_banco.postos)..where(
          (t) => t.id.equals(id) & _veiculos.escopoDe(t.issuer, t.subject),
        ))
        .write(
          emUso.isEmpty
              ? PostosCompanion(excluidoEm: Value(_agora()))
              : const PostosCompanion(ativo: Value(false)),
        );
  });
}
