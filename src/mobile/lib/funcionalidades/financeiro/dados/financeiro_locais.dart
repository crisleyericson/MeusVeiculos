import 'package:drift/drift.dart'
    show
        BooleanExpressionOperators,
        Expression,
        GeneratedColumn,
        OrderingTerm,
        Value;

import '../../../nucleo/armazenamento/banco_local.dart' hide Veiculo;
import '../../veiculos/dados/registros_locais.dart';
import '../../veiculos/dominio/registros.dart';
import '../dominio/categorias.dart';
import '../dominio/lancamentos.dart';
import '../dominio/repositorio.dart';

/// Despesas, receitas e categorias da garagem aberta (schema 8).
///
/// Toda operação roda em uma única transação do banco. O odômetro opcional da
/// despesa vive em uma leitura vinculada (`despesa_id`), gravada, alterada,
/// removida e restaurada junto com a despesa pelas mesmas regras de sequência,
/// retroatividade, conflito e correção dos demais lançamentos. Receita não tem
/// odômetro. A notificação dos lembretes por km acontece após o commit e só
/// quando uma leitura mudou.
class FinanceiroLocais implements FinanceiroRepositorio {
  const FinanceiroLocais(this._registros);

  final RegistrosLocais _registros;

  BancoLocal get _banco => _registros.banco;

  Expression<bool> _escopo(
    GeneratedColumn<String> issuer,
    GeneratedColumn<String> subject,
  ) => _registros.veiculos.escopoDe(issuer, subject);

  // Consultas auxiliares

  @override
  Future<int?> ultimoKm(String veiculoId) =>
      _registros.odometroAtual(veiculoId);

  @override
  Future<void> ajustarDataLeituraInicial(String veiculoId, DateTime dataHora) =>
      _registros.ajustarDataLeituraInicial(veiculoId, dataHora);

  Future<Map<String, CategoriaPersonalizada>> _personalizadas() async => {
    for (final l in await _linhasCategorias()) l.id: _categoriaLinha(l),
  };

  Future<List<CategoriaFinanceiraLinha>> _linhasCategorias() =>
      (_banco.select(_banco.categoriasFinanceiras)
            ..where((t) => t.excluidoEm.isNull() & _escopo(t.issuer, t.subject))
            ..orderBy([
              (t) => OrderingTerm.asc(t.criadoEm),
              (t) => OrderingTerm.asc(t.nome),
            ]))
          .get();

  static CategoriaPersonalizada _categoriaLinha(CategoriaFinanceiraLinha l) =>
      CategoriaPersonalizada(
        id: l.id,
        tipo: TipoLancamento.porNome(l.tipo) ?? TipoLancamento.despesa,
        nome: l.nome,
        ativa: l.ativa,
      );

  /// Categoria gravada de um lançamento. Um valor desconhecido cai na
  /// categoria genérica do tipo, sem perder o lançamento.
  static CategoriaFinanceira _categoriaDe(
    TipoLancamento tipo,
    String? padrao,
    String? id,
    Map<String, CategoriaPersonalizada> personalizadas,
  ) {
    if (id != null && personalizadas[id] != null) return personalizadas[id]!;
    if (tipo == TipoLancamento.despesa) {
      return CategoriaDespesa.porNome(padrao) ?? CategoriaDespesa.outros;
    }
    return CategoriaReceita.porNome(padrao) ?? CategoriaReceita.outras;
  }

  /// Confere a categoria escolhida contra o banco (existência, conta, tipo e
  /// situação) e devolve as colunas a gravar. [mantida] é a categoria já
  /// gravada no lançamento em edição, aceita mesmo arquivada.
  Future<({String? padrao, String? id})> _categoriaGravar(
    CategoriaFinanceira escolhida,
    TipoLancamento tipo,
    CategoriaFinanceira? mantida,
  ) async {
    if (escolhida.tipo != tipo) {
      throw const RegistroInvalido('A categoria não é do tipo do lançamento.');
    }
    if (!escolhida.personalizada) {
      return (
        padrao: switch (escolhida) {
          CategoriaDespesa c => c.name,
          CategoriaReceita c => c.name,
          _ => throw const RegistroInvalido('Categoria inválida.'),
        },
        id: null,
      );
    }
    final c = escolhida as CategoriaPersonalizada;
    final linha =
        await (_banco.select(_banco.categoriasFinanceiras)..where(
              (t) =>
                  t.id.equals(c.id) &
                  t.tipo.equals(tipo.name) &
                  t.excluidoEm.isNull() &
                  _escopo(t.issuer, t.subject),
            ))
            .getSingleOrNull();
    if (linha == null) {
      throw const RegistroInvalido('Categoria não encontrada.');
    }
    if (!linha.ativa && mantida?.chave != c.chave) {
      throw RegistroInvalido(
        'A categoria “${linha.nome}” está arquivada. Escolha outra.',
      );
    }
    return (padrao: null, id: linha.id);
  }

  // Despesas

  @override
  Future<List<Despesa>> listarDespesas(String veiculoId) async {
    final pers = await _personalizadas();
    final linhas =
        await (_banco.select(_banco.despesas)
              ..where(
                (t) =>
                    t.veiculoId.equals(veiculoId) &
                    t.excluidoEm.isNull() &
                    _escopo(t.issuer, t.subject),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.dataHora),
                (t) => OrderingTerm.desc(t.criadoEm),
              ]))
            .get();
    final leituras = {
      for (final l
          in await (_banco.select(_banco.leiturasOdometro)..where(
                (t) =>
                    t.veiculoId.equals(veiculoId) &
                    t.despesaId.isNotNull() &
                    t.excluidoEm.isNull() &
                    _escopo(t.issuer, t.subject),
              ))
              .get())
        l.despesaId!: l,
    };
    return [
      for (final d in linhas)
        Despesa(
          id: d.id,
          veiculoId: d.veiculoId,
          dataHora: d.dataHora,
          categoria: _categoriaDe(
            TipoLancamento.despesa,
            d.categoriaPadrao,
            d.categoriaId,
            pers,
          ),
          valorCentavos: d.valorCentavos,
          descricao: d.descricao,
          km: leituras[d.id]?.km,
          forma: FormaPagamento.porNome(d.formaPagamento),
          estabelecimento: d.estabelecimento,
          observacao: d.observacao,
          motivoCorrecao: leituras[d.id]?.motivoCorrecao,
        ),
    ];
  }

  Future<LeituraLinha?> _leituraAtiva(String despesaId) =>
      (_banco.select(_banco.leiturasOdometro)..where(
            (t) => t.despesaId.equals(despesaId) & t.excluidoEm.isNull(),
          ))
          .getSingleOrNull();

  @override
  Future<String> salvarDespesa(
    String veiculoId,
    DadosDespesa dados, {
    String? id,
  }) async {
    var leituraMudou = false;
    final registro = await _banco.transaction(() async {
      await _registros.exigirVeiculo(veiculoId);
      final pers = await _personalizadas();
      final anterior = id == null
          ? null
          : await (_banco.select(_banco.despesas)..where(
                  (t) =>
                      t.id.equals(id) &
                      t.veiculoId.equals(veiculoId) &
                      t.excluidoEm.isNull() &
                      _escopo(t.issuer, t.subject),
                ))
                .getSingleOrNull();
      if (id != null && anterior == null) {
        throw const RegistroInvalido('Despesa não encontrada.');
      }
      final mantida = anterior == null
          ? null
          : _categoriaDe(
              TipoLancamento.despesa,
              anterior.categoriaPadrao,
              anterior.categoriaId,
              pers,
            );
      final d = dados.normalizada();
      final erro = validarDespesa(
        d,
        anterior: mantida,
        agora: _registros.agora(),
      );
      if (erro != null) throw RegistroInvalido(erro);
      final categoria = await _categoriaGravar(
        d.categoria,
        TipoLancamento.despesa,
        mantida,
      );
      final data = _registros.normalizarDataHora(d.dataHora);
      final leitura = id == null ? null : await _leituraAtiva(id);
      final km = d.km;
      final motivo = d.motivoCorrecao;
      final agora = _registros.agora();

      if (km != null &&
          (leitura == null ||
              leitura.km != km ||
              leitura.dataHora != data ||
              leitura.motivoCorrecao != motivo)) {
        await _registros.validarLeitura(
          veiculoId,
          km,
          data,
          motivoCorrecao: motivo,
          ignorarId: leitura?.id,
        );
      }

      final registro = id ?? gerarIdOpaco();
      final campos = DespesasCompanion(
        dataHora: Value(data),
        categoriaPadrao: Value(categoria.padrao),
        categoriaId: Value(categoria.id),
        descricao: Value(d.descricao),
        valorCentavos: Value(d.valorCentavos),
        formaPagamento: Value(d.forma?.name),
        estabelecimento: Value(d.estabelecimento),
        observacao: Value(d.observacao),
        atualizadoEm: Value(agora),
      );
      if (id == null) {
        await _banco
            .into(_banco.despesas)
            .insert(
              campos.copyWith(
                id: Value(registro),
                veiculoId: Value(veiculoId),
                issuer: Value(_registros.veiculos.issuer),
                subject: Value(_registros.veiculos.subject),
              ),
            );
      } else {
        await (_banco.update(
          _banco.despesas,
        )..where((t) => t.id.equals(id))).write(campos);
      }

      if (km != null) {
        await _registros.gravarLeituraVinculada(
          leitura,
          veiculoId: veiculoId,
          data: data,
          km: km,
          motivo: motivo,
          agora: agora,
          origem: OrigemLeitura.despesa,
          despesaId: registro,
        );
        leituraMudou = true;
      } else if (leitura != null) {
        // Limpar o odômetro remove só a leitura vinculada (nunca cria
        // regressão nem toca em outros registros).
        await (_banco.update(
          _banco.leiturasOdometro,
        )..where((t) => t.id.equals(leitura.id))).write(
          LeiturasOdometroCompanion(
            excluidoEm: Value(agora),
            atualizadoEm: Value(agora),
          ),
        );
        leituraMudou = true;
      }
      return registro;
    });
    if (leituraMudou) await _registros.notificarOdometroAlterado(veiculoId);
    return registro;
  }

  @override
  Future<void> excluirDespesa(String id) => _marcarExclusaoDespesa(id, true);

  @override
  Future<void> desfazerExclusaoDespesa(String id) =>
      _marcarExclusaoDespesa(id, false);

  /// A despesa e a leitura vinculada saem e voltam juntas. Só a leitura que
  /// saiu *com* a despesa (mesmo instante de exclusão) é restaurada; leituras
  /// removidas antes por edição continuam excluídas. Desfazer reavalia a
  /// leitura: em conflito a transação é desfeita e a despesa segue excluída.
  Future<void> _marcarExclusaoDespesa(String id, bool excluir) async {
    var leituraMudou = false;
    final veiculoId = await _banco.transaction(() async {
      final atual =
          await (_banco.select(_banco.despesas)
                ..where((t) => t.id.equals(id) & _escopo(t.issuer, t.subject)))
              .getSingleOrNull();
      if (atual == null) {
        throw const RegistroInvalido('Despesa não encontrada.');
      }
      final jaExcluida = atual.excluidoEm != null;
      if (excluir == jaExcluida) return atual.veiculoId; // idempotente
      var agora = _registros.agora();
      if (excluir) {
        // O instante da exclusão identifica a leitura que sai junto. Se uma
        // leitura removida antes por edição tem o mesmo instante, desloca 1 s
        // para que o desfazer nunca a confunda com a que saiu agora.
        while ((await (_banco.select(_banco.leiturasOdometro)..where(
                  (t) => t.despesaId.equals(id) & t.excluidoEm.equals(agora),
                ))
                .get())
            .isNotEmpty) {
          agora = agora.add(const Duration(seconds: 1));
        }
        await (_banco.update(
          _banco.despesas,
        )..where((t) => t.id.equals(id))).write(
          DespesasCompanion(
            excluidoEm: Value(agora),
            atualizadoEm: Value(agora),
          ),
        );
        final n =
            await (_banco.update(
                  _banco.leiturasOdometro,
                )..where((t) => t.despesaId.equals(id) & t.excluidoEm.isNull()))
                .write(
                  LeiturasOdometroCompanion(
                    excluidoEm: Value(agora),
                    atualizadoEm: Value(agora),
                  ),
                );
        leituraMudou = n > 0;
      } else {
        final saidaJunto = atual.excluidoEm!;
        await (_banco.update(
          _banco.despesas,
        )..where((t) => t.id.equals(id))).write(
          DespesasCompanion(
            excluidoEm: const Value(null),
            atualizadoEm: Value(agora),
          ),
        );
        final restauradas =
            await (_banco.select(_banco.leiturasOdometro)..where(
                  (t) =>
                      t.despesaId.equals(id) & t.excluidoEm.equals(saidaJunto),
                ))
                .get();
        for (final l in restauradas) {
          await (_banco.update(
            _banco.leiturasOdometro,
          )..where((t) => t.id.equals(l.id))).write(
            LeiturasOdometroCompanion(
              excluidoEm: const Value(null),
              atualizadoEm: Value(agora),
            ),
          );
          // Conflito desfaz a transação inteira.
          await _registros.validarLeituraRestaurada(l);
        }
        leituraMudou = restauradas.isNotEmpty;
      }
      return atual.veiculoId;
    });
    if (leituraMudou) await _registros.notificarOdometroAlterado(veiculoId);
  }

  // Receitas

  @override
  Future<List<Receita>> listarReceitas(String veiculoId) async {
    final pers = await _personalizadas();
    final linhas =
        await (_banco.select(_banco.receitas)
              ..where(
                (t) =>
                    t.veiculoId.equals(veiculoId) &
                    t.excluidoEm.isNull() &
                    _escopo(t.issuer, t.subject),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.dataHora),
                (t) => OrderingTerm.desc(t.criadoEm),
              ]))
            .get();
    return [
      for (final r in linhas)
        Receita(
          id: r.id,
          veiculoId: r.veiculoId,
          dataHora: r.dataHora,
          categoria: _categoriaDe(
            TipoLancamento.receita,
            r.categoriaPadrao,
            r.categoriaId,
            pers,
          ),
          valorCentavos: r.valorCentavos,
          descricao: r.descricao,
          forma: FormaPagamento.porNome(r.formaRecebimento),
          origem: r.origem,
          observacao: r.observacao,
        ),
    ];
  }

  @override
  Future<String> salvarReceita(
    String veiculoId,
    DadosReceita dados, {
    String? id,
  }) => _banco.transaction(() async {
    await _registros.exigirVeiculo(veiculoId);
    final pers = await _personalizadas();
    final anterior = id == null
        ? null
        : await (_banco.select(_banco.receitas)..where(
                (t) =>
                    t.id.equals(id) &
                    t.veiculoId.equals(veiculoId) &
                    t.excluidoEm.isNull() &
                    _escopo(t.issuer, t.subject),
              ))
              .getSingleOrNull();
    if (id != null && anterior == null) {
      throw const RegistroInvalido('Receita não encontrada.');
    }
    final mantida = anterior == null
        ? null
        : _categoriaDe(
            TipoLancamento.receita,
            anterior.categoriaPadrao,
            anterior.categoriaId,
            pers,
          );
    final r = dados.normalizada();
    final erro = validarReceita(
      r,
      anterior: mantida,
      agora: _registros.agora(),
    );
    if (erro != null) throw RegistroInvalido(erro);
    final categoria = await _categoriaGravar(
      r.categoria,
      TipoLancamento.receita,
      mantida,
    );
    final data = _registros.normalizarDataHora(r.dataHora);
    final registro = id ?? gerarIdOpaco();
    final campos = ReceitasCompanion(
      dataHora: Value(data),
      categoriaPadrao: Value(categoria.padrao),
      categoriaId: Value(categoria.id),
      descricao: Value(r.descricao),
      valorCentavos: Value(r.valorCentavos),
      formaRecebimento: Value(r.forma?.name),
      origem: Value(r.origem),
      observacao: Value(r.observacao),
      atualizadoEm: Value(_registros.agora()),
    );
    if (id == null) {
      await _banco
          .into(_banco.receitas)
          .insert(
            campos.copyWith(
              id: Value(registro),
              veiculoId: Value(veiculoId),
              issuer: Value(_registros.veiculos.issuer),
              subject: Value(_registros.veiculos.subject),
            ),
          );
    } else {
      await (_banco.update(
        _banco.receitas,
      )..where((t) => t.id.equals(id))).write(campos);
    }
    return registro;
  });

  @override
  Future<void> excluirReceita(String id) => _marcarExclusaoReceita(id, true);

  @override
  Future<void> desfazerExclusaoReceita(String id) =>
      _marcarExclusaoReceita(id, false);

  Future<void> _marcarExclusaoReceita(
    String id,
    bool excluir,
  ) => _banco.transaction(() async {
    final atual =
        await (_banco.select(_banco.receitas)
              ..where((t) => t.id.equals(id) & _escopo(t.issuer, t.subject)))
            .getSingleOrNull();
    if (atual == null) {
      throw const RegistroInvalido('Receita não encontrada.');
    }
    if (excluir == (atual.excluidoEm != null)) return;
    final agora = _registros.agora();
    await (_banco.update(_banco.receitas)..where((t) => t.id.equals(id))).write(
      ReceitasCompanion(
        excluidoEm: Value(excluir ? agora : null),
        atualizadoEm: Value(agora),
      ),
    );
  });

  // Categorias personalizadas

  @override
  Future<List<CategoriaPersonalizada>> listarCategorias() async => [
    for (final l in await _linhasCategorias()) _categoriaLinha(l),
  ];

  @override
  Future<CategoriaPersonalizada> criarCategoria(
    TipoLancamento tipo,
    String nome,
  ) => _traduzirUnicidade(
    () => _banco.transaction(() async {
      final existentes = await listarCategorias();
      final erro = validarNomeCategoria(nome, tipo, existentes);
      if (erro != null) throw RegistroInvalido(erro);
      final gravado = nomeCategoriaGravado(nome);
      final id = gerarIdOpaco();
      await _banco
          .into(_banco.categoriasFinanceiras)
          .insert(
            CategoriasFinanceirasCompanion.insert(
              id: id,
              issuer: Value(_registros.veiculos.issuer),
              subject: Value(_registros.veiculos.subject),
              tipo: tipo.name,
              nome: gravado,
              nomeNormalizado: normalizarNomeCategoria(gravado),
            ),
          );
      return CategoriaPersonalizada(id: id, tipo: tipo, nome: gravado);
    }),
  );

  @override
  Future<CategoriaPersonalizada> renomearCategoria(String id, String nome) =>
      _traduzirUnicidade(
        () => _banco.transaction(() async {
          final atual = await _categoria(id);
          final erro = validarNomeCategoria(
            nome,
            TipoLancamento.porNome(atual.tipo) ?? TipoLancamento.despesa,
            await listarCategorias(),
            ignorarId: id,
          );
          if (erro != null) throw RegistroInvalido(erro);
          final gravado = nomeCategoriaGravado(nome);
          await (_banco.update(
            _banco.categoriasFinanceiras,
          )..where((t) => t.id.equals(id))).write(
            CategoriasFinanceirasCompanion(
              nome: Value(gravado),
              nomeNormalizado: Value(normalizarNomeCategoria(gravado)),
              atualizadoEm: Value(_registros.agora()),
            ),
          );
          return _categoriaLinha(await _categoria(id));
        }),
      );

  @override
  Future<void> arquivarCategoria(String id) => _definirAtiva(id, false);

  @override
  Future<void> reativarCategoria(String id) => _definirAtiva(id, true);

  Future<void> _definirAtiva(String id, bool ativa) =>
      _banco.transaction(() async {
        await _categoria(id);
        await (_banco.update(
          _banco.categoriasFinanceiras,
        )..where((t) => t.id.equals(id))).write(
          CategoriasFinanceirasCompanion(
            ativa: Value(ativa),
            atualizadoEm: Value(_registros.agora()),
          ),
        );
      });

  Future<CategoriaFinanceiraLinha> _categoria(String id) async {
    final linha =
        await (_banco.select(_banco.categoriasFinanceiras)..where(
              (t) =>
                  t.id.equals(id) &
                  t.excluidoEm.isNull() &
                  _escopo(t.issuer, t.subject),
            ))
            .getSingleOrNull();
    if (linha == null) {
      throw const RegistroInvalido('Categoria não encontrada.');
    }
    return linha;
  }

  /// O índice único é a última defesa contra nomes duplicados (corrida entre
  /// duas gravações); vira a mesma recusa exibível da validação.
  Future<T> _traduzirUnicidade<T>(Future<T> Function() acao) async {
    try {
      return await acao();
    } catch (e) {
      // Sem dependência direta de sqlite3: reconhece pelo texto do erro.
      if (e is! RegistroInvalido &&
          e.toString().contains('UNIQUE constraint')) {
        throw const RegistroInvalido('Já existe uma categoria com esse nome.');
      }
      rethrow;
    }
  }
}
