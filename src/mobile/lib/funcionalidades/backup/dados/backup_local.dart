import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Insertable, Table, TableInfo, Value;

import '../../../nucleo/armazenamento/banco_local.dart';
import '../../../nucleo/formatacao/numeros.dart';
import '../../financeiro/dominio/categorias.dart';
import '../../financeiro/dominio/lancamentos.dart';
import '../../lembretes/dados/notificacoes_lembretes.dart'
    show escopoContaNotificacao, ProtocoloRestauracaoNotificacoes;
import '../../veiculos/dados/veiculo_repositorio_local.dart';
import '../../veiculos/dominio/manutencoes.dart';
import '../../veiculos/dominio/registros.dart';
import '../../veiculos/dominio/veiculo_regras.dart';

const formatoBackup = 'meusveiculos-backup';

/// Formato 2 acrescenta combustíveis, leituras, abastecimentos e postos; o 3
/// acrescenta manutenções (app 1.4.0); o 4 acrescenta lembretes e vencimentos;
/// o 5 acrescenta categorias financeiras, despesas, receitas e as leituras de
/// odômetro de despesas. Os formatos 1 a 4 continuam aceitos pelos contratos
/// originais (sem os arrays novos e sem a origem `despesa`).
const versaoBackup = 5;
const tamanhoMaximoBackup = 5 * 1024 * 1024;

/// Arquivo que não pode ser restaurado. A mensagem pode ser exibida.
class BackupInvalido implements Exception {
  const BackupInvalido([
    this.mensagem = 'Este arquivo não é um backup válido.',
  ]);
  final String mensagem;
}

/// Lançamento do arquivo recusado, com o motivo, para ser mostrado à pessoa.
class RegistroRecusado {
  const RegistroRecusado({
    required this.veiculo,
    required this.origem,
    required this.dataHora,
    required this.km,
    required this.motivo,
  });

  /// Apelido, modelo ou placa do veículo.
  final String veiculo;

  /// Tipo do lançamento (abastecimento, manutenção, leitura...).
  final String origem;
  final DateTime? dataHora;
  final int? km;
  final String motivo;
}

/// A restauração foi bloqueada por registros incompatíveis; o banco não mudou.
class RestauracaoBloqueada implements Exception {
  const RestauracaoBloqueada(this.recusados, this.validos);
  final List<RegistroRecusado> recusados;
  final int validos;
}

/// O contador de restauração mudou entre o bloqueio e a transação (estado
/// inesperado): a transação foi desfeita e o banco não mudou.
class RestauracaoInconsistente implements Exception {
  const RestauracaoInconsistente();

  @override
  String toString() => 'RestauracaoInconsistente';
}

/// Contagens de uma restauração (prévia ou efetivada).
class ResumoRestauracao {
  const ResumoRestauracao({
    required this.adicionados,
    required this.substituidos,
    required this.mantidos,
    this.registrosNovos = 0,
    this.recusados = const [],
    this.validos = 0,
  });

  /// Abastecimentos e leituras avulsas acrescentados.
  final int registrosNovos;

  /// Lançamentos do arquivo incompatíveis com as regras de negócio. Enquanto
  /// houver algum, a restauração é bloqueada: nada é gravado (sem parcial).
  final List<RegistroRecusado> recusados;

  /// Lançamentos do arquivo que passaram em todas as regras.
  final int validos;

  bool get bloqueada => recusados.isNotEmpty;

  final int adicionados;
  final int substituidos;

  /// Já existiam e ficaram como estavam.
  final int mantidos;
}

/// Arquivo já validado, pronto para restaurar.
class ConteudoBackup {
  const ConteudoBackup({
    required this.versao,
    required this.veiculos,
    this.combustiveis = const [],
    this.leituras = const [],
    this.abastecimentos = const [],
    this.postos = const [],
    this.manutencoes = const [],
    this.lembretes = const [],
    this.categoriasFinanceiras = const [],
    this.despesas = const [],
    this.receitas = const [],
  });

  final int versao;
  final List<VeiculosCompanion> veiculos;
  final List<VeiculoCombustiveisCompanion> combustiveis;
  final List<LeiturasOdometroCompanion> leituras;
  final List<AbastecimentosCompanion> abastecimentos;
  final List<PostosCompanion> postos;
  final List<ManutencoesCompanion> manutencoes;
  final List<LembretesCompanion> lembretes;
  final List<CategoriasFinanceirasCompanion> categoriasFinanceiras;
  final List<DespesasCompanion> despesas;
  final List<ReceitasCompanion> receitas;
}

/// Exporta e restaura somente a garagem do escopo do repositório. O arquivo
/// não leva identificadores de conta.
class BackupLocal {
  BackupLocal(this._repositorio, {this.protocolo});

  final VeiculoRepositorioLocal _repositorio;

  /// Coordena a restauração com o bloqueio durável de notificações (Android).
  /// Sem ele (testes/plataformas sem notificações) a restauração apenas grava
  /// o marcador `geracao_restauracao` na mesma transação.
  final ProtocoloRestauracaoNotificacoes? protocolo;

  BancoLocal get _banco => _repositorio.banco;

  Future<({Uint8List bytes, int total})> exportar({DateTime? agora}) async {
    final linhas = await (_banco.select(
      _banco.veiculos,
    )..where(_repositorio.escopo)).get();
    final ids = {for (final v in linhas) v.id};
    final combustiveis =
        (await (_banco.select(
              _banco.veiculoCombustiveis,
            )..where((t) => _repositorio.escopoDe(t.issuer, t.subject))).get())
            .where((c) => ids.contains(c.veiculoId));
    final abastecimentos =
        (await (_banco.select(
              _banco.abastecimentos,
            )..where((t) => _repositorio.escopoDe(t.issuer, t.subject))).get())
            .where((a) => ids.contains(a.veiculoId))
            .toList();
    final idsAbastecimentos = {for (final a in abastecimentos) a.id};
    final despesas =
        (await (_banco.select(
              _banco.despesas,
            )..where((t) => _repositorio.escopoDe(t.issuer, t.subject))).get())
            .where((d) => ids.contains(d.veiculoId))
            .toList();
    final despesasPorId = {for (final d in despesas) d.id: d};
    final receitas =
        (await (_banco.select(
              _banco.receitas,
            )..where((t) => _repositorio.escopoDe(t.issuer, t.subject))).get())
            .where((r) => ids.contains(r.veiculoId));
    final categorias = await (_banco.select(
      _banco.categoriasFinanceiras,
    )..where((t) => _repositorio.escopoDe(t.issuer, t.subject))).get();
    // Cada despesa leva no máximo uma leitura: a que vale com ela (ativa, ou a
    // que saiu junto com a despesa excluída). Leituras removidas antes por
    // edição do odômetro são marcas de exclusão sem lançamento visível e não
    // entram no arquivo.
    bool leituraDeDespesaVale(LeituraLinha l) {
      final d = despesasPorId[l.despesaId];
      if (d == null) return false;
      return d.excluidoEm == null
          ? l.excluidoEm == null
          : l.excluidoEm == d.excluidoEm;
    }

    final leituras =
        (await (_banco.select(
              _banco.leiturasOdometro,
            )..where((t) => _repositorio.escopoDe(t.issuer, t.subject))).get())
            .where(
              (l) =>
                  ids.contains(l.veiculoId) &&
                  (l.despesaId == null || leituraDeDespesaVale(l)),
            );
    final manutencoes =
        (await (_banco.select(
              _banco.manutencoes,
            )..where((t) => _repositorio.escopoDe(t.issuer, t.subject))).get())
            .where((m) => ids.contains(m.veiculoId))
            .toList();
    final idsManutencoes = {for (final m in manutencoes) m.id};
    final lembretes =
        (await (_banco.select(
              _banco.lembretes,
            )..where((t) => _repositorio.escopoDe(t.issuer, t.subject))).get())
            .where((l) => ids.contains(l.veiculoId))
            .toList();
    final idsLembretes = {for (final l in lembretes) l.id};
    final postos = await (_banco.select(
      _banco.postos,
    )..where((t) => _repositorio.escopoDe(t.issuer, t.subject))).get();
    final idsPostos = {for (final p in postos) p.id};

    final bytes = utf8.encode(
      jsonEncode({
        'formato': formatoBackup,
        'versao': versaoBackup,
        'geradoEm': (agora ?? DateTime.now()).toUtc().toIso8601String(),
        'veiculos': [
          for (final v in linhas)
            {
              'id': v.id,
              'ativo': v.ativo,
              'principal': v.principal,
              'criadoEm': _segundos(v.criadoEm),
              'atualizadoEm': _segundos(v.atualizadoEm),
              'apelido': v.apelido,
              'marca': v.marca,
              'modelo': v.modelo,
              'ano': v.ano,
              'odometroInicialKm': v.odometroInicialKm,
              'placaNormalizada': v.placaNormalizada,
              'tipo': v.tipo,
              'capacidadeTanqueMl': v.capacidadeTanqueMl,
              'capacidadeGnvMilesimosM3': v.capacidadeGnvMilesimosM3,
            },
        ],
        'combustiveis': [
          for (final c in combustiveis)
            {
              ..._comuns(c.id, c.criadoEm, c.atualizadoEm, c.excluidoEm),
              'veiculoId': c.veiculoId,
              'combustivel': c.combustivel,
            },
        ],
        'leituras': [
          for (final l in leituras)
            {
              ..._comuns(l.id, l.criadoEm, l.atualizadoEm, l.excluidoEm),
              'veiculoId': l.veiculoId,
              'dataHora': _segundos(l.dataHora),
              'km': l.km,
              'origem': l.origem,
              'abastecimentoId': idsAbastecimentos.contains(l.abastecimentoId)
                  ? l.abastecimentoId
                  : null,
              'manutencaoId': idsManutencoes.contains(l.manutencaoId)
                  ? l.manutencaoId
                  : null,
              'despesaId': l.despesaId,
              'motivoCorrecao': l.motivoCorrecao,
              'observacao': l.observacao,
            },
        ],
        'abastecimentos': [
          for (final a in abastecimentos)
            {
              ..._comuns(a.id, a.criadoEm, a.atualizadoEm, a.excluidoEm),
              'veiculoId': a.veiculoId,
              'dataHora': _segundos(a.dataHora),
              'combustivel': a.combustivel,
              'quantidadeMilesimos': a.quantidadeMilesimos,
              'precoMilesimos': a.precoMilesimos,
              'totalCentavos': a.totalCentavos,
              'tanqueCheio': a.tanqueCheio,
              'esqueceuAnterior': a.esqueceuAnterior,
              'postoId': idsPostos.contains(a.postoId) ? a.postoId : null,
              'observacao': a.observacao,
            },
        ],
        'manutencoes': [
          for (final m in manutencoes)
            {
              ..._comuns(m.id, m.criadoEm, m.atualizadoEm, m.excluidoEm),
              'veiculoId': m.veiculoId,
              'dataHora': _segundos(m.dataHora),
              'tipo': m.tipo,
              'categoria': m.categoria,
              'descricao': m.descricao,
              'pecasCentavos': m.pecasCentavos,
              'maoDeObraCentavos': m.maoDeObraCentavos,
              'totalCentavos': m.totalCentavos,
              'oficina': m.oficina,
              'observacao': m.observacao,
            },
        ],
        'categoriasFinanceiras': [
          for (final c in categorias)
            {
              ..._comuns(c.id, c.criadoEm, c.atualizadoEm, c.excluidoEm),
              'tipo': c.tipo,
              'nome': c.nome,
              'ativa': c.ativa,
            },
        ],
        'despesas': [
          for (final d in despesas)
            {
              ..._comuns(d.id, d.criadoEm, d.atualizadoEm, d.excluidoEm),
              'veiculoId': d.veiculoId,
              'dataHora': _segundos(d.dataHora),
              'categoriaPadrao': d.categoriaPadrao,
              'categoriaId': d.categoriaId,
              'descricao': d.descricao,
              'valorCentavos': d.valorCentavos,
              'formaPagamento': d.formaPagamento,
              'estabelecimento': d.estabelecimento,
              'observacao': d.observacao,
            },
        ],
        'receitas': [
          for (final r in receitas)
            {
              ..._comuns(r.id, r.criadoEm, r.atualizadoEm, r.excluidoEm),
              'veiculoId': r.veiculoId,
              'dataHora': _segundos(r.dataHora),
              'categoriaPadrao': r.categoriaPadrao,
              'categoriaId': r.categoriaId,
              'descricao': r.descricao,
              'valorCentavos': r.valorCentavos,
              'formaRecebimento': r.formaRecebimento,
              'origem': r.origem,
              'observacao': r.observacao,
            },
        ],
        'postos': [
          for (final p in postos)
            {
              ..._comuns(p.id, p.criadoEm, p.atualizadoEm, p.excluidoEm),
              'nome': p.nome,
              'bandeira': p.bandeira,
              'cidade': p.cidade,
              'ativo': p.ativo,
            },
        ],
        'lembretes': [
          for (final l in lembretes)
            {
              ..._comuns(l.id, l.criadoEm, l.atualizadoEm, l.excluidoEm),
              'veiculoId': l.veiculoId,
              'titulo': l.titulo,
              'observacao': l.observacao,
              'dataAlvo': l.dataAlvo == null ? null : _segundos(l.dataAlvo!),
              'horaNotificacaoMinutos': l.horaNotificacaoMinutos,
              'odometroAlvoKm': l.odometroAlvoKm,
              'antecedenciaDias': l.antecedenciaDias,
              'antecedenciaKm': l.antecedenciaKm,
              'recorrenciaDias': l.recorrenciaDias,
              'recorrenciaMeses': l.recorrenciaMeses,
              'recorrenciaKm': l.recorrenciaKm,
              'categoriaManutencao': l.categoriaManutencao,
              'manutencaoOrigemId':
                  idsManutencoes.contains(l.manutencaoOrigemId)
                  ? l.manutencaoOrigemId
                  : null,
              'manutencaoConclusaoId':
                  idsManutencoes.contains(l.manutencaoConclusaoId)
                  ? l.manutencaoConclusaoId
                  : null,
              'lembreteOrigemId': idsLembretes.contains(l.lembreteOrigemId)
                  ? l.lembreteOrigemId
                  : null,
              'concluidoEm': l.concluidoEm == null
                  ? null
                  : _segundos(l.concluidoEm!),
              'odometroConclusaoKm': l.odometroConclusaoKm,
              'notificadoProximoEm': l.notificadoProximoEm == null
                  ? null
                  : _segundos(l.notificadoProximoEm!),
              'notificadoVencidoEm': l.notificadoVencidoEm == null
                  ? null
                  : _segundos(l.notificadoVencidoEm!),
            },
        ],
      }),
    );
    // Nunca entrega um arquivo que a própria restauração recusaria.
    ler(bytes);
    return (bytes: bytes, total: linhas.length);
  }

  static int _segundos(DateTime data) => data.millisecondsSinceEpoch ~/ 1000;

  static Map<String, Object?> _comuns(
    String id,
    DateTime criadoEm,
    DateTime atualizadoEm,
    DateTime? excluidoEm,
  ) => {
    'id': id,
    'criadoEm': _segundos(criadoEm),
    'atualizadoEm': _segundos(atualizadoEm),
    'excluidoEm': excluidoEm == null ? null : _segundos(excluidoEm),
  };

  /// Valida o arquivo inteiro antes de qualquer gravação.
  ConteudoBackup ler(Uint8List bytes) {
    if (bytes.length > tamanhoMaximoBackup) {
      throw const BackupInvalido('Arquivo grande demais para um backup.');
    }
    final Object? dados;
    try {
      dados = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const BackupInvalido();
    }
    if (dados is! Map<String, dynamic> || dados['formato'] != formatoBackup) {
      throw const BackupInvalido();
    }
    final versao = dados['versao'];
    if (versao is! int || versao < 1) throw const BackupInvalido();
    if (versao > versaoBackup) {
      throw const BackupInvalido(
        'Este backup foi criado por uma versão mais nova do aplicativo.',
      );
    }

    // Os arrays financeiros só existem a partir do formato 5; num formato
    // anterior indicam arquivo adulterado ou rotulado errado.
    if (versao < 5 &&
        const [
          'categoriasFinanceiras',
          'despesas',
          'receitas',
        ].any(dados.containsKey)) {
      throw const BackupInvalido();
    }

    final placas = <String>{};
    final veiculos = _lista(
      dados,
      'veiculos',
      (r) => _veiculo(r, placas, versao),
    );
    if (versao == 1) {
      return ConteudoBackup(versao: versao, veiculos: veiculos);
    }
    final idsVeiculos = {for (final v in veiculos) v.id.value};

    final postos = _lista(dados, 'postos', (r) {
      final nome = r.campo<String>('nome');
      final excluidoEm = r.dataOpcional('excluidoEm');
      // Nomes que só diferem por maiúsculas são unificados ao restaurar.
      r.exigir(nome.trim().isNotEmpty);
      return PostosCompanion(
        id: Value(r.id),
        criadoEm: Value(r.data('criadoEm')),
        atualizadoEm: Value(r.data('atualizadoEm')),
        excluidoEm: Value(excluidoEm),
        nome: Value(nome),
        bandeira: Value(r.campo<String?>('bandeira')),
        cidade: Value(r.campo<String?>('cidade')),
        ativo: Value(r.campo<bool>('ativo')),
      );
    });
    final idsPostos = {for (final p in postos) p.id.value};

    String veiculoId(_Registro r) {
      final valor = r.campo<String>('veiculoId');
      r.exigir(idsVeiculos.contains(valor));
      return valor;
    }

    String combustivel(_Registro r) {
      final valor = r.campo<String>('combustivel');
      r.exigir(Combustivel.porNome(valor) != null);
      return valor;
    }

    final pares = <String>{};
    final combustiveis = _lista(dados, 'combustiveis', (r) {
      final veiculo = veiculoId(r);
      final nome = combustivel(r);
      r.exigir(pares.add('$veiculo/$nome'));
      return VeiculoCombustiveisCompanion(
        id: Value(r.id),
        criadoEm: Value(r.data('criadoEm')),
        atualizadoEm: Value(r.data('atualizadoEm')),
        excluidoEm: Value(r.dataOpcional('excluidoEm')),
        veiculoId: Value(veiculo),
        combustivel: Value(nome),
      );
    });

    final abastecimentos = _lista(dados, 'abastecimentos', (r) {
      final quantidade = r.campo<int>('quantidadeMilesimos');
      final preco = r.campo<int>('precoMilesimos');
      final total = r.campo<int>('totalCentavos');
      final posto = r.campo<String?>('postoId');
      r.exigir(
        quantidade > 0 &&
            preco > 0 &&
            total > 0 &&
            (posto == null || idsPostos.contains(posto)),
      );
      return AbastecimentosCompanion(
        id: Value(r.id),
        criadoEm: Value(r.data('criadoEm')),
        atualizadoEm: Value(r.data('atualizadoEm')),
        excluidoEm: Value(r.dataOpcional('excluidoEm')),
        veiculoId: Value(veiculoId(r)),
        dataHora: Value(r.data('dataHora')),
        combustivel: Value(combustivel(r)),
        quantidadeMilesimos: Value(quantidade),
        precoMilesimos: Value(preco),
        totalCentavos: Value(total),
        tanqueCheio: Value(r.campo<bool>('tanqueCheio')),
        // Ausente nos backups anteriores à 1.3.0.
        esqueceuAnterior: Value(r.campo<bool?>('esqueceuAnterior') ?? false),
        postoId: Value(posto),
        observacao: Value(r.campo<String?>('observacao')),
      );
    });
    final idsAbastecimentos = {for (final a in abastecimentos) a.id.value};

    final manutencoes = versao < 3
        ? <ManutencoesCompanion>[]
        : _lista(dados, 'manutencoes', (r) {
            final total = r.campo<int>('totalCentavos');
            final pecas = r.campo<int?>('pecasCentavos');
            final maoDeObra = r.campo<int?>('maoDeObraCentavos');
            r.exigir(
              total >= 0 &&
                  (pecas ?? 0) >= 0 &&
                  (maoDeObra ?? 0) >= 0 &&
                  TipoManutencao.porNome(r.campo<String>('tipo')) != null &&
                  CategoriaManutencao.porNome(r.campo<String>('categoria')) !=
                      null,
            );
            return ManutencoesCompanion(
              id: Value(r.id),
              criadoEm: Value(r.data('criadoEm')),
              atualizadoEm: Value(r.data('atualizadoEm')),
              excluidoEm: Value(r.dataOpcional('excluidoEm')),
              veiculoId: Value(veiculoId(r)),
              dataHora: Value(r.data('dataHora')),
              tipo: Value(r.campo<String>('tipo')),
              categoria: Value(r.campo<String>('categoria')),
              descricao: Value(r.campo<String?>('descricao')),
              pecasCentavos: Value(pecas),
              maoDeObraCentavos: Value(maoDeObra),
              totalCentavos: Value(total),
              oficina: Value(r.campo<String?>('oficina')),
              observacao: Value(r.campo<String?>('observacao')),
            );
          });
    final idsManutencoes = {for (final m in manutencoes) m.id.value};

    // Em lembretes, ler() valida apenas estrutura e tipos para que registros
    // identificáveis com regras/vínculos inválidos sejam apresentados na prévia
    // D-R1 contra o estado final efetivo (locais mantidos + substituídos + importados).
    final lembretes = versao < 4
        ? <LembretesCompanion>[]
        : _lista(dados, 'lembretes', (r) {
            final veiculo = r.campo<String>('veiculoId');
            final titulo = r.campo<String>('titulo');
            final dataAlvo = r.dataOpcional('dataAlvo');
            final horaMinutos = r.campo<int>('horaNotificacaoMinutos');
            final odometroAlvoKm = r.campo<int?>('odometroAlvoKm');
            final antecedenciaDias = r.campo<int?>('antecedenciaDias');
            final antecedenciaKm = r.campo<int?>('antecedenciaKm');
            final recorrenciaDias = r.campo<int?>('recorrenciaDias');
            final recorrenciaMeses = r.campo<int?>('recorrenciaMeses');
            final recorrenciaKm = r.campo<int?>('recorrenciaKm');
            final categoria = r.campo<String?>('categoriaManutencao');
            final manutencaoOrigem = r.campo<String?>('manutencaoOrigemId');
            final manutencaoConclusao = r.campo<String?>(
              'manutencaoConclusaoId',
            );
            final lembreteOrigem = r.campo<String?>('lembreteOrigemId');
            final concluidoEm = r.dataOpcional('concluidoEm');
            final odometroConclusaoKm = r.campo<int?>('odometroConclusaoKm');
            return LembretesCompanion(
              id: Value(r.id),
              criadoEm: Value(r.data('criadoEm')),
              atualizadoEm: Value(r.data('atualizadoEm')),
              excluidoEm: Value(r.dataOpcional('excluidoEm')),
              veiculoId: Value(veiculo),
              titulo: Value(titulo),
              observacao: Value(r.campo<String?>('observacao')),
              dataAlvo: Value(dataAlvo),
              horaNotificacaoMinutos: Value(horaMinutos),
              odometroAlvoKm: Value(odometroAlvoKm),
              antecedenciaDias: Value(antecedenciaDias),
              antecedenciaKm: Value(antecedenciaKm),
              recorrenciaDias: Value(recorrenciaDias),
              recorrenciaMeses: Value(recorrenciaMeses),
              recorrenciaKm: Value(recorrenciaKm),
              categoriaManutencao: Value(categoria),
              manutencaoOrigemId: Value(manutencaoOrigem),
              manutencaoConclusaoId: Value(manutencaoConclusao),
              lembreteOrigemId: Value(lembreteOrigem),
              concluidoEm: Value(concluidoEm),
              odometroConclusaoKm: Value(odometroConclusaoKm),
              notificadoProximoEm: Value(r.dataOpcional('notificadoProximoEm')),
              notificadoVencidoEm: Value(r.dataOpcional('notificadoVencidoEm')),
            );
          });

    final categorias = versao < 5
        ? <CategoriasFinanceirasCompanion>[]
        : _lista(dados, 'categoriasFinanceiras', (r) {
            final tipo = r.campo<String>('tipo');
            final nome = r.campo<String>('nome');
            r.exigir(
              TipoLancamento.porNome(tipo) != null &&
                  nome.trim().isNotEmpty &&
                  normalizarNomeCategoria(nome).isNotEmpty &&
                  r.dataOpcional('excluidoEm') == null,
            );
            return CategoriasFinanceirasCompanion(
              id: Value(r.id),
              criadoEm: Value(r.data('criadoEm')),
              atualizadoEm: Value(r.data('atualizadoEm')),
              excluidoEm: const Value(null),
              tipo: Value(tipo),
              nome: Value(nome),
              nomeNormalizado: Value(normalizarNomeCategoria(nome)),
              ativa: Value(r.campo<bool>('ativa')),
            );
          });

    ({String? padrao, String? categoriaId}) categoriaDe(
      _Registro r,
      TipoLancamento tipo,
    ) {
      final padrao = r.campo<String?>('categoriaPadrao');
      final id = r.campo<String?>('categoriaId');
      final valida = switch (tipo) {
        TipoLancamento.despesa => CategoriaDespesa.porNome(padrao) != null,
        TipoLancamento.receita => CategoriaReceita.porNome(padrao) != null,
      };
      // Exatamente uma entre a categoria inicial e a personalizada.
      r.exigir((padrao == null) != (id == null) && (padrao == null || valida));
      return (padrao: padrao, categoriaId: id);
    }

    int valorCentavos(_Registro r) {
      final valor = r.campo<int>('valorCentavos');
      r.exigir(valor > 0 && valor <= valorMaximoCentavos);
      return valor;
    }

    String? forma(_Registro r, String campo) {
      final nome = r.campo<String?>(campo);
      r.exigir(nome == null || FormaPagamento.porNome(nome) != null);
      return nome;
    }

    final despesas = versao < 5
        ? <DespesasCompanion>[]
        : _lista(dados, 'despesas', (r) {
            final categoria = categoriaDe(r, TipoLancamento.despesa);
            return DespesasCompanion(
              id: Value(r.id),
              criadoEm: Value(r.data('criadoEm')),
              atualizadoEm: Value(r.data('atualizadoEm')),
              excluidoEm: Value(r.dataOpcional('excluidoEm')),
              veiculoId: Value(veiculoId(r)),
              dataHora: Value(r.data('dataHora')),
              categoriaPadrao: Value(categoria.padrao),
              categoriaId: Value(categoria.categoriaId),
              descricao: Value(r.campo<String?>('descricao')),
              valorCentavos: Value(valorCentavos(r)),
              formaPagamento: Value(forma(r, 'formaPagamento')),
              estabelecimento: Value(r.campo<String?>('estabelecimento')),
              observacao: Value(r.campo<String?>('observacao')),
            );
          });
    final idsDespesas = {for (final d in despesas) d.id.value};
    final receitas = versao < 5
        ? <ReceitasCompanion>[]
        : _lista(dados, 'receitas', (r) {
            final categoria = categoriaDe(r, TipoLancamento.receita);
            return ReceitasCompanion(
              id: Value(r.id),
              criadoEm: Value(r.data('criadoEm')),
              atualizadoEm: Value(r.data('atualizadoEm')),
              excluidoEm: Value(r.dataOpcional('excluidoEm')),
              veiculoId: Value(veiculoId(r)),
              dataHora: Value(r.data('dataHora')),
              categoriaPadrao: Value(categoria.padrao),
              categoriaId: Value(categoria.categoriaId),
              descricao: Value(r.campo<String?>('descricao')),
              valorCentavos: Value(valorCentavos(r)),
              formaRecebimento: Value(forma(r, 'formaRecebimento')),
              origem: Value(r.campo<String?>('origem')),
              observacao: Value(r.campo<String?>('observacao')),
            );
          });

    final leituras = _lista(dados, 'leituras', (r) {
      final km = r.campo<int>('km');
      final origem = r.campo<String>('origem');
      final abastecimento = r.campo<String?>('abastecimentoId');
      // Ausente nos formatos 1 e 2.
      final manutencao = versao < 3 ? null : r.campo<String?>('manutencaoId');
      // Ausente nos formatos anteriores ao 5, que não aceitam a origem.
      final despesa = r.campo<String?>('despesaId');
      // Formatos anteriores ao 5 não conhecem o vínculo.
      r.exigir(versao >= 5 || despesa == null);
      r.exigir(
        km >= 0 &&
            (origem != OrigemLeitura.despesa.name || versao >= 5) &&
            (origem == OrigemLeitura.despesa.name) == (despesa != null) &&
            (despesa == null || idsDespesas.contains(despesa)) &&
            (manutencao == null || idsManutencoes.contains(manutencao)) &&
            (origem == OrigemLeitura.manutencao.name) == (manutencao != null) &&
            OrigemLeitura.values.any((o) => o.name == origem) &&
            (abastecimento == null ||
                idsAbastecimentos.contains(abastecimento)) &&
            // Só a leitura de abastecimento aponta para um abastecimento, e a
            // inicial tem o id fixo que a migração também usa.
            (origem == OrigemLeitura.abastecimento.name ||
                abastecimento == null) &&
            (origem != OrigemLeitura.inicial.name ||
                r.id == 'inicial-${veiculoId(r)}'),
      );
      return LeiturasOdometroCompanion(
        id: Value(r.id),
        criadoEm: Value(r.data('criadoEm')),
        atualizadoEm: Value(r.data('atualizadoEm')),
        excluidoEm: Value(r.dataOpcional('excluidoEm')),
        veiculoId: Value(veiculoId(r)),
        dataHora: Value(r.data('dataHora')),
        km: Value(km),
        origem: Value(origem),
        abastecimentoId: Value(abastecimento),
        manutencaoId: Value(manutencao),
        despesaId: Value(despesa),
        motivoCorrecao: Value(r.campo<String?>('motivoCorrecao')),
        observacao: Value(r.campo<String?>('observacao')),
      );
    });

    return ConteudoBackup(
      versao: versao,
      veiculos: veiculos,
      combustiveis: combustiveis,
      leituras: leituras,
      abastecimentos: abastecimentos,
      postos: postos,
      manutencoes: manutencoes,
      lembretes: lembretes,
      categoriasFinanceiras: categorias,
      despesas: despesas,
      receitas: receitas,
    );
  }

  static List<T> _lista<T>(
    Map<String, dynamic> dados,
    String nome,
    T Function(_Registro) converter,
  ) {
    final itens = dados[nome];
    if (itens is! List) throw const BackupInvalido();
    final ids = <String>{};
    return [
      for (final item in itens)
        if (item is Map<String, dynamic>)
          converter(_Registro(item, ids))
        else
          throw const BackupInvalido(),
    ];
  }

  VeiculosCompanion _veiculo(_Registro r, Set<String> placas, int versao) {
    final placa = r.campo<String?>('placaNormalizada');
    final odometro = r.campo<int?>('odometroInicialKm');
    r.exigir(
      (odometro == null || odometro >= 0) &&
          (placa == null ||
              (placa == VeiculoRegras.normalizarPlaca(placa) &&
                  VeiculoRegras.placa(placa) == null &&
                  placas.add(placa))),
    );
    // Ausentes no formato 1: a substituição não apaga o que o arquivo não
    // conhece.
    var tipo = const Value<String?>.absent();
    var tanque = const Value<int?>.absent();
    var gnv = const Value<int?>.absent();
    if (versao >= 2) {
      final nomeTipo = r.campo<String?>('tipo');
      final capacidade = r.campo<int?>('capacidadeTanqueMl');
      final capacidadeGnv = r.campo<int?>('capacidadeGnvMilesimosM3');
      r.exigir(
        (nomeTipo == null || TipoVeiculo.porNome(nomeTipo) != null) &&
            (capacidade == null || capacidade > 0) &&
            (capacidadeGnv == null || capacidadeGnv > 0),
      );
      tipo = Value(nomeTipo);
      tanque = Value(capacidade);
      gnv = Value(capacidadeGnv);
    }
    return VeiculosCompanion(
      id: Value(r.id),
      ativo: Value(r.campo<bool>('ativo')),
      principal: Value(r.campo<bool>('principal')),
      criadoEm: Value(r.data('criadoEm')),
      atualizadoEm: Value(r.data('atualizadoEm')),
      apelido: Value(r.campo<String?>('apelido')),
      marca: Value(r.campo<String?>('marca')),
      modelo: Value(r.campo<String?>('modelo')),
      ano: Value(r.campo<int?>('ano')),
      odometroInicialKm: Value(odometro),
      placaNormalizada: Value(placa),
      tipo: tipo,
      capacidadeTanqueMl: tanque,
      capacidadeGnvMilesimosM3: gnv,
    );
  }

  /// Calcula o que [restaurar] faria, sem gravar.
  Future<ResumoRestauracao> prever(
    ConteudoBackup conteudo, {
    bool substituir = false,
  }) => _aplicar(conteudo, substituir: substituir, gravar: false);

  /// Nunca apaga. Valida o arquivo inteiro antes de gravar e grava tudo ou
  /// nada: havendo registro recusado, lança [RestauracaoBloqueada] sem alterar
  /// o banco.
  Future<ResumoRestauracao> restaurar(
    ConteudoBackup conteudo, {
    bool substituir = false,
  }) async {
    final escopoNotificacao = escopoContaNotificacao(
      _repositorio.issuer,
      _repositorio.subject,
    );
    Future<ResumoRestauracao> transacao(int? geracaoEsperada) =>
        _banco.transaction(() async {
          final previa = await _aplicar(
            conteudo,
            substituir: substituir,
            gravar: false,
          );
          if (previa.bloqueada) {
            throw RestauracaoBloqueada(previa.recusados, previa.validos);
          }
          final aplicado = await _aplicar(
            conteudo,
            substituir: substituir,
            gravar: true,
          );
          // Marcador de reconstrução na MESMA transação (compare-and-set contra
          // a geração lida antes do bloqueio nativo): divergência aborta e
          // desfaz tudo.
          final registrou = await _banco
              .registrarRestauracaoPendenteNotificacoes(
                escopoNotificacao,
                esperada: geracaoEsperada,
              );
          if (!registrou) throw const RestauracaoInconsistente();
          return aplicado;
        });

    final protocolo = this.protocolo;
    if (protocolo == null) return transacao(null);
    // Validação integral ANTES de bloquear o nativo ou alterar qualquer dado.
    final previa = await _aplicar(
      conteudo,
      substituir: substituir,
      gravar: false,
    );
    if (previa.bloqueada) {
      throw RestauracaoBloqueada(previa.recusados, previa.validos);
    }
    return protocolo.executarRestauracao(transacao);
  }

  Future<ResumoRestauracao> _aplicar(
    ConteudoBackup conteudo, {
    required bool substituir,
    required bool gravar,
  }) => _banco.transaction(() async {
    final tabela = _banco.veiculos;
    final doEscopo = await (_banco.select(
      tabela,
    )..where(_repositorio.escopo)).get();
    final idsDoEscopo = {for (final v in doEscopo) v.id};
    final todos = await _banco.select(tabela).get();
    final idsDeOutros = {for (final v in todos) v.id}..removeAll(idsDoEscopo);
    final donoDaPlaca = {
      for (final v in doEscopo)
        if (v.placaNormalizada != null) v.placaNormalizada!: v.id,
    };
    String? principal = [
      for (final v in doEscopo)
        if (v.ativo && v.principal) v.id,
    ].firstOrNull;

    var adicionados = 0, substituidos = 0, mantidos = 0;
    final conflitos = <RegistroRecusado>[];
    final aceitos = {...idsDoEscopo};
    final substituidosV1 = <String, int?>{};
    for (final registro in conteudo.veiculos) {
      final id = registro.id.value;
      final existe = idsDoEscopo.contains(id);
      final placa = registro.placaNormalizada.value;
      void conflito(String motivo) => conflitos.add(
        RegistroRecusado(
          veiculo: _nomeVeiculo(
            registro.apelido.value,
            registro.modelo.value,
            placa,
            id,
          ),
          origem: 'Veículo',
          dataHora: null,
          km: null,
          motivo: motivo,
        ),
      );
      if (idsDeOutros.contains(id)) {
        conflito('Identificador já em uso neste aparelho.');
        continue;
      }
      if (existe && !substituir) {
        mantidos++;
        continue;
      }
      if (placa != null && (donoDaPlaca[placa] ?? id) != id) {
        // Mesma placa com identificador diferente não é o mesmo veículo.
        conflito(
          'A placa $placa já está em uso por outro veículo desta garagem, '
          'com identificador diferente.',
        );
        continue;
      }
      final marcarPrincipal =
          registro.ativo.value &&
          registro.principal.value &&
          (principal == null || principal == id);
      if (marcarPrincipal) {
        principal = id;
      } else if (principal == id) {
        principal = null;
      }
      donoDaPlaca.removeWhere((_, dono) => dono == id);
      if (placa != null) donoDaPlaca[placa] = id;
      existe ? substituidos++ : adicionados++;
      aceitos.add(id);
      final km = registro.odometroInicialKm.value;
      if (existe && conteudo.versao == 1) substituidosV1[id] = km;
      if (!gravar) continue;

      final dados = registro.copyWith(
        principal: Value(marcarPrincipal),
        issuer: Value(_repositorio.issuer),
        subject: Value(_repositorio.subject),
      );
      if (existe) {
        await (_banco.update(
          tabela,
        )..where((t) => t.id.equals(id))).write(dados);
      } else {
        await _banco.into(tabela).insert(dados);
      }
    }

    final nomes = {
      for (final v in doEscopo)
        v.id: _nomeVeiculo(v.apelido, v.modelo, v.placaNormalizada, v.id),
      for (final v in conteudo.veiculos)
        v.id.value: _nomeVeiculo(
          v.apelido.value,
          v.modelo.value,
          v.placaNormalizada.value,
          v.id.value,
        ),
    };
    final aplicados = await _aplicarRegistros(
      conteudo,
      aceitos,
      nomes,
      substituir: substituir,
      gravar: gravar,
      trocasIniciais: substituidosV1,
    );

    if (gravar) {
      for (final MapEntry(:key, :value) in substituidosV1.entries) {
        // Sem odômetro inicial no arquivo, a leitura inicial antiga sai junto.
        await (_banco.update(
          _banco.leiturasOdometro,
        )..where((t) => t.id.equals('inicial-$key'))).write(
          value == null
              ? LeiturasOdometroCompanion(excluidoEm: Value(DateTime.now()))
              : LeiturasOdometroCompanion(km: Value(value)),
        );
      }
      // Arquivos do formato 1 não trazem leituras.
      await _banco.criarLeiturasIniciais();
    }
    return ResumoRestauracao(
      adicionados: adicionados,
      substituidos: substituidos,
      mantidos: mantidos,
      registrosNovos: aplicados.novos,
      // Conflito de veículo bloqueia como qualquer outro registro recusado.
      recusados: [...conflitos, ...aplicados.recusados],
      validos: aplicados.validos + conteudo.veiculos.length - conflitos.length,
    );
  });

  /// Mescla os registros dos veículos aceitos. Devolve quantos lançamentos são
  /// novos.
  Future<({int novos, List<RegistroRecusado> recusados, int validos})>
  _aplicarRegistros(
    ConteudoBackup conteudo,
    Set<String> veiculos,
    Map<String, String> nomes, {
    required bool substituir,
    required bool gravar,
    required Map<String, int?> trocasIniciais,
  }) async {
    var novos = 0;
    final recusadosPosto = <RegistroRecusado>[];
    final issuer = Value(_repositorio.issuer);
    final subject = Value(_repositorio.subject);
    bool doEscopo(String? i, String? s) =>
        i == _repositorio.issuer && s == _repositorio.subject;

    Future<void> gravarEm<T extends Table, D>(
      TableInfo<T, D> tabela,
      Insertable<D> dados, {
      required D? atualizar,
      bool conta = false,
    }) async {
      if (atualizar == null) {
        if (conta) novos++;
        if (gravar) await _banco.into(tabela).insert(dados);
      } else if (substituir && gravar) {
        // Os registros do arquivo trazem todas as colunas.
        await _banco.update(tabela).replace(dados);
      }
    }

    // Postos: o mesmo nome no escopo reaproveita o posto já cadastrado.
    final postos = await _banco.select(_banco.postos).get();
    final destinoPosto = <String, String?>{};
    final doArquivo = <String, String>{};
    for (final posto in conteudo.postos) {
      final id = posto.id.value;
      final atual = postos.where((p) => p.id == id).firstOrNull;
      if (atual != null && !doEscopo(atual.issuer, atual.subject)) {
        // Perder o posto dos abastecimentos seria descarte silencioso.
        recusadosPosto.add(
          RegistroRecusado(
            veiculo: posto.nome.value,
            origem: 'Posto',
            dataHora: null,
            km: null,
            motivo: 'Identificador já em uso neste aparelho.',
          ),
        );
        destinoPosto[id] = null;
        continue;
      }
      final homonimo = posto.excluidoEm.value != null
          ? null
          : postos
                .where(
                  (p) =>
                      p.id != id &&
                      p.excluidoEm == null &&
                      doEscopo(p.issuer, p.subject) &&
                      p.nome.toLowerCase() == posto.nome.value.toLowerCase(),
                )
                .firstOrNull;
      if (homonimo != null) {
        destinoPosto[id] = homonimo.id;
        continue;
      }
      final chave = posto.nome.value.toLowerCase();
      if (posto.excluidoEm.value == null) {
        final repetido = doArquivo[chave];
        if (repetido != null && repetido != id) {
          destinoPosto[id] = repetido;
          continue;
        }
        doArquivo[chave] = id;
      }
      destinoPosto[id] = id;
      await gravarEm(
        _banco.postos,
        posto.copyWith(issuer: issuer, subject: subject),
        atualizar: atual,
      );
    }

    final combustiveis = await _banco.select(_banco.veiculoCombustiveis).get();
    for (final item in conteudo.combustiveis) {
      if (!veiculos.contains(item.veiculoId.value)) continue;
      final atual = combustiveis
          .where(
            (c) =>
                c.id == item.id.value ||
                (c.veiculoId == item.veiculoId.value &&
                    c.combustivel == item.combustivel.value),
          )
          .firstOrNull;
      if (atual != null && !doEscopo(atual.issuer, atual.subject)) continue;
      await gravarEm(
        _banco.veiculoCombustiveis,
        item.copyWith(
          id: atual == null ? item.id : Value(atual.id),
          issuer: issuer,
          subject: subject,
        ),
        atualizar: atual,
      );
    }

    // Ordem do odômetro (mesma regra do lançamento manual), conferida em ordem
    // cronológica: uma correção no meio do histórico vale para os posteriores.
    final historico = <String, List<({DateTime data, int km, bool corrige})>>{};
    // Com "substituir", as leituras do arquivo trocam as locais de mesmo id.
    final idsDoArquivo = {for (final l in conteudo.leituras) l.id.value};
    // Arquivo do formato 1 com "substituir" troca o km da leitura inicial.
    final iniciaisTrocados = {
      for (final e in trocasIniciais.entries)
        if (e.value != null) 'inicial-${e.key}': e.value!,
    };
    for (final l in await _banco.select(_banco.leiturasOdometro).get()) {
      if (l.excluidoEm != null || !doEscopo(l.issuer, l.subject)) continue;
      if (substituir && idsDoArquivo.contains(l.id)) continue;
      if (iniciaisTrocados[l.id] != null && iniciaisTrocados[l.id] != l.km) {
        continue;
      }
      (historico[l.veiculoId] ??= []).add((
        data: l.dataHora,
        km: l.km,
        corrige: l.motivoCorrecao != null,
      ));
    }

    /// Nulo se aceita (e então entra no histórico); senão, o motivo.
    String? conflitoDeOrdem(
      String veiculo,
      DateTime data,
      int km,
      bool corrige,
    ) {
      final ordenada = [...(historico[veiculo] ?? [])]
        ..sort((a, b) => a.data.compareTo(b.data));
      final anterior = ordenada.where((l) => !l.data.isAfter(data)).lastOrNull;
      final posterior = ordenada.where((l) => l.data.isAfter(data)).firstOrNull;
      final maximo = posterior != null && !posterior.corrige
          ? posterior.km
          : null;
      String? motivo;
      if (!corrige) {
        if (anterior != null && km < anterior.km) {
          motivo =
              'Odômetro menor que a leitura anterior '
              '(${_km(anterior.km)} em ${_dia(anterior.data)}).';
        } else if (maximo != null && km > maximo) {
          motivo =
              'Odômetro maior que a leitura seguinte '
              '(${_km(maximo)} em ${_dia(posterior!.data)}).';
        }
      }
      if (motivo == null) {
        (historico[veiculo] ??= []).add((data: data, km: km, corrige: corrige));
      }
      return motivo;
    }

    final porVinculo = <String, int>{};
    for (final l in conteudo.leituras) {
      final v =
          l.manutencaoId.value ?? l.abastecimentoId.value ?? l.despesaId.value;
      if (v != null) porVinculo[v] = (porVinculo[v] ?? 0) + 1;
    }
    final leituraDoAbastecimento = {
      for (final l in conteudo.leituras)
        if (l.abastecimentoId.value != null) l.abastecimentoId.value!: l,
    };
    final leituraDaManutencao = {
      for (final l in conteudo.leituras)
        if (l.manutencaoId.value != null) l.manutencaoId.value!: l,
    };
    final existentes = {
      for (final m in await _banco.select(_banco.manutencoes).get()) m.id: m,
    };
    final abastecimentos = {
      for (final a in await _banco.select(_banco.abastecimentos).get()) a.id: a,
    };
    final leituras = {
      for (final l in await _banco.select(_banco.leiturasOdometro).get())
        l.id: l,
    };
    final lembretesExistentes = {
      for (final l in await _banco.select(_banco.lembretes).get()) l.id: l,
    };
    final categoriasLocais = {
      for (final c in await _banco.select(_banco.categoriasFinanceiras).get())
        c.id: c,
    };
    final despesasLocais = {
      for (final d in await _banco.select(_banco.despesas).get()) d.id: d,
    };
    final receitasLocais = {
      for (final r in await _banco.select(_banco.receitas).get()) r.id: r,
    };
    // Leitura que vale com a despesa local: a ativa, ou a que saiu junto com a
    // despesa excluída (as removidas antes por edição não contam).
    final leituraLocalDaDespesa = <String, String>{};
    for (final l in leituras.values) {
      final d = l.despesaId == null ? null : despesasLocais[l.despesaId];
      if (d == null) continue;
      if (d.excluidoEm == null
          ? l.excluidoEm == null
          : l.excluidoEm == d.excluidoEm) {
        leituraLocalDaDespesa[d.id] = l.id;
      }
    }
    final leituraDaDespesa = {
      for (final l in conteudo.leituras)
        if (l.despesaId.value != null) l.despesaId.value!: l,
    };

    final leituraLocalDaManutencao = {
      for (final l in leituras.values)
        if (l.manutencaoId != null) l.manutencaoId!: l.id,
    };
    final leituraLocalDoAbastecimento = {
      for (final l in leituras.values)
        if (l.abastecimentoId != null) l.abastecimentoId!: l.id,
    };

    // Cada lançamento do arquivo é conferido e, se incompatível, listado com o
    // motivo. Nada é descartado em silêncio.
    final recusados = <String, RegistroRecusado>{};
    var total = 0;
    void recusar(
      String chave,
      String veiculo,
      String origem,
      DateTime? data,
      int? km,
      String motivo,
    ) => recusados[chave] = RegistroRecusado(
      veiculo: nomes[veiculo] ?? veiculo,
      origem: origem,
      dataHora: data,
      km: km,
      motivo: motivo,
    );

    /// Vínculo, conta, veículo e exclusão do lançamento com a sua leitura.
    void conferirVinculo({
      required String id,
      required String chave,
      required String origem,
      required String veiculo,
      required DateTime lancamentoData,
      required DateTime? excluidoEm,
      required LeiturasOdometroCompanion? leitura,
      required bool outraConta,
      required String? idLeituraLocal,
      required int leiturasDoArquivo,
    }) {
      total++;
      final data = leitura?.dataHora.value ?? lancamentoData;
      final km = leitura?.km.value;
      if (outraConta) {
        recusar(
          chave,
          veiculo,
          origem,
          data,
          km,
          'Identificador já em uso neste aparelho.',
        );
      } else if (leitura == null) {
        recusar(
          chave,
          veiculo,
          origem,
          data,
          km,
          'Sem leitura de odômetro vinculada.',
        );
      } else if (leiturasDoArquivo > 1) {
        recusar(
          chave,
          veiculo,
          origem,
          data,
          km,
          'Mais de uma leitura de odômetro vinculada.',
        );
      } else if (idLeituraLocal != null && idLeituraLocal != leitura.id.value) {
        recusar(
          chave,
          veiculo,
          origem,
          data,
          km,
          'A leitura vinculada difere da já registrada neste aparelho.',
        );
      } else if (leituras[leitura.id.value] != null &&
          !doEscopo(
            leituras[leitura.id.value]!.issuer,
            leituras[leitura.id.value]!.subject,
          )) {
        recusar(
          chave,
          veiculo,
          origem,
          data,
          km,
          'Identificador da leitura já em uso neste aparelho.',
        );
      } else if (_ligadaAOutro(leituras[leitura.id.value], id)) {
        recusar(
          chave,
          veiculo,
          origem,
          data,
          km,
          'A leitura vinculada já pertence a outro lançamento neste aparelho.',
        );
      } else if (leitura.veiculoId.value != veiculo) {
        recusar(
          chave,
          veiculo,
          origem,
          data,
          km,
          'A leitura de odômetro vinculada pertence a outro veículo.',
        );
      } else if ((leitura.excluidoEm.value == null) != (excluidoEm == null)) {
        recusar(
          chave,
          veiculo,
          origem,
          data,
          km,
          'Estado de exclusão diferente entre o lançamento e a leitura.',
        );
      }
    }

    final candidatos =
        <
          ({
            String chave,
            String veiculo,
            String origem,
            DateTime data,
            int km,
            bool corrige,
          })
        >[];
    void candidato(
      String chave,
      String veiculo,
      String origem,
      LeiturasOdometroCompanion l,
    ) {
      if (recusados.containsKey(chave) || l.excluidoEm.value != null) return;
      candidatos.add((
        chave: chave,
        veiculo: veiculo,
        origem: origem,
        data: l.dataHora.value,
        km: l.km.value,
        corrige: l.motivoCorrecao.value != null,
      ));
    }

    for (final item in conteudo.manutencoes) {
      final id = item.id.value;
      final veiculo = item.veiculoId.value;
      if (!veiculos.contains(veiculo)) continue;
      final atual = existentes[id];
      final leitura = leituraDaManutencao[id];
      conferirVinculo(
        id: id,
        chave: 'm:$id',
        origem: 'Manutenção',
        veiculo: veiculo,
        lancamentoData: item.dataHora.value,
        excluidoEm: item.excluidoEm.value,
        leitura: leitura,
        outraConta: atual != null && !doEscopo(atual.issuer, atual.subject),
        idLeituraLocal: leituraLocalDaManutencao[id],
        leiturasDoArquivo: porVinculo[id] ?? 0,
      );
      if (atual != null &&
          doEscopo(atual.issuer, atual.subject) &&
          atual.veiculoId != veiculo) {
        recusar(
          'm:$id',
          veiculo,
          'Manutenção',
          leitura?.dataHora.value ?? item.dataHora.value,
          leitura?.km.value,
          'Identificador já pertence a outro veículo neste aparelho.',
        );
      }
      if ((atual == null || substituir) && leitura != null) {
        candidato('m:$id', veiculo, 'Manutenção', leitura);
      }
    }
    for (final item in conteudo.abastecimentos) {
      final id = item.id.value;
      final veiculo = item.veiculoId.value;
      if (!veiculos.contains(veiculo)) continue;
      final atual = abastecimentos[id];
      final leitura = leituraDoAbastecimento[id];
      conferirVinculo(
        id: id,
        chave: 'a:$id',
        origem: 'Abastecimento',
        veiculo: veiculo,
        lancamentoData: item.dataHora.value,
        excluidoEm: item.excluidoEm.value,
        leitura: leitura,
        outraConta: atual != null && !doEscopo(atual.issuer, atual.subject),
        idLeituraLocal: leituraLocalDoAbastecimento[id],
        leiturasDoArquivo: porVinculo[id] ?? 0,
      );
      if ((atual == null || substituir) && leitura != null) {
        candidato('a:$id', veiculo, 'Abastecimento', leitura);
      }
    }
    for (final item in conteudo.leituras) {
      final id = item.id.value;
      final veiculo = item.veiculoId.value;
      if (!veiculos.contains(veiculo) ||
          item.abastecimentoId.value != null ||
          item.manutencaoId.value != null ||
          item.despesaId.value != null) {
        continue;
      }
      total++;
      final atual = leituras[id];
      final origem = OrigemLeitura.values.byName(item.origem.value).rotulo;
      if (atual != null && !doEscopo(atual.issuer, atual.subject)) {
        recusar(
          'l:$id',
          veiculo,
          origem,
          item.dataHora.value,
          item.km.value,
          'Identificador já em uso neste aparelho.',
        );
      } else if (atual != null &&
          (atual.abastecimentoId != null ||
              atual.manutencaoId != null ||
              atual.despesaId != null)) {
        // Soltar a leitura de um lançamento deixaria o lançamento sem odômetro.
        recusar(
          'l:$id',
          veiculo,
          origem,
          item.dataHora.value,
          item.km.value,
          'A leitura já está vinculada a um lançamento neste aparelho.',
        );
      } else if (atual == null || substituir) {
        candidato('l:$id', veiculo, origem, item);
      }
    }
    // Financeiro (formato 5). Categorias: estado final = locais do escopo
    // (mantidas ou substituídas) + novas do arquivo.
    final categoriasFinais = <String, CategoriaPersonalizada>{
      for (final c in categoriasLocais.values)
        if (doEscopo(c.issuer, c.subject))
          c.id: CategoriaPersonalizada(
            id: c.id,
            tipo: TipoLancamento.porNome(c.tipo) ?? TipoLancamento.despesa,
            nome: c.nome,
            ativa: c.ativa,
          ),
    };
    // Primeiro as que substituem categorias locais, depois as novas: o nome
    // liberado por uma renomeação do arquivo pode ser usado por outra nova.
    final categoriasOrdenadas = [
      ...conteudo.categoriasFinanceiras.where(
        (c) => categoriasLocais.containsKey(c.id.value),
      ),
      ...conteudo.categoriasFinanceiras.where(
        (c) => !categoriasLocais.containsKey(c.id.value),
      ),
    ];
    for (final item in categoriasOrdenadas) {
      final id = item.id.value;
      final tipo = TipoLancamento.porNome(item.tipo.value)!;
      total++;
      void recusarCategoria(String motivo) =>
          recusar('cat:$id', item.nome.value, 'Categoria', null, null, motivo);
      final local = categoriasLocais[id];
      if (local != null && !doEscopo(local.issuer, local.subject)) {
        recusarCategoria('Identificador já em uso neste aparelho.');
        continue;
      }
      if (local != null && !substituir) continue; // mantida como está
      if (local != null && local.tipo != item.tipo.value) {
        recusarCategoria(
          'Identificador já pertence a uma categoria de outro tipo neste '
          'aparelho.',
        );
        continue;
      }
      final erro = validarNomeCategoria(
        item.nome.value,
        tipo,
        categoriasFinais.values,
        ignorarId: id,
      );
      if (erro != null) {
        recusarCategoria(erro);
        continue;
      }
      categoriasFinais[id] = CategoriaPersonalizada(
        id: id,
        tipo: tipo,
        nome: item.nome.value,
        ativa: item.ativa.value,
      );
    }

    /// Motivo da recusa da categoria personalizada [id] para lançamentos do
    /// [tipo], ou nulo.
    String? motivoCategoria(String? id, TipoLancamento tipo) {
      if (id == null) return null;
      final c = categoriasFinais[id];
      if (c == null) {
        return 'A categoria personalizada não existe nesta conta.';
      }
      if (c.tipo != tipo) return 'A categoria personalizada é de outro tipo.';
      return null;
    }

    for (final item in conteudo.despesas) {
      final id = item.id.value;
      final veiculo = item.veiculoId.value;
      if (!veiculos.contains(veiculo)) continue;
      total++;
      final atual = despesasLocais[id];
      final leitura = leituraDaDespesa[id];
      final local = leituraLocalDaDespesa[id];
      final noLocal = leitura == null ? null : leituras[leitura.id.value];
      final chave = 'd:$id';
      void recusarDespesa(String motivo) => recusar(
        chave,
        veiculo,
        'Despesa',
        leitura?.dataHora.value ?? item.dataHora.value,
        leitura?.km.value,
        motivo,
      );
      if (atual != null && !doEscopo(atual.issuer, atual.subject)) {
        recusarDespesa('Identificador já em uso neste aparelho.');
      } else if (atual != null && atual.veiculoId != veiculo) {
        recusarDespesa(
          'Identificador já pertence a outro veículo neste aparelho.',
        );
      } else if ((porVinculo[id] ?? 0) > 1) {
        recusarDespesa('Mais de uma leitura de odômetro vinculada.');
      } else if (atual != null &&
          (substituir
              ? (local != null && leitura?.id.value != local)
              : (leitura != null && leitura.id.value != local))) {
        // Nada é apagado nem solto: o odômetro local precisa coincidir.
        recusarDespesa(
          'A leitura de odômetro da despesa difere da já registrada neste '
          'aparelho.',
        );
      } else if (leitura != null &&
          noLocal != null &&
          !doEscopo(noLocal.issuer, noLocal.subject)) {
        recusarDespesa('Identificador da leitura já em uso neste aparelho.');
      } else if (leitura != null && _ligadaAOutro(noLocal, id)) {
        recusarDespesa(
          'A leitura vinculada já pertence a outro lançamento neste aparelho.',
        );
      } else if (leitura != null &&
          noLocal != null &&
          noLocal.origem != OrigemLeitura.despesa.name) {
        recusarDespesa(
          'A leitura vinculada já existe neste aparelho com outra origem.',
        );
      } else if (leitura != null && leitura.veiculoId.value != veiculo) {
        recusarDespesa(
          'A leitura de odômetro vinculada pertence a outro veículo.',
        );
      } else if (leitura != null &&
          (leitura.excluidoEm.value == null) !=
              (item.excluidoEm.value == null)) {
        recusarDespesa(
          'Estado de exclusão diferente entre o lançamento e a leitura.',
        );
      } else if (atual == null || substituir) {
        final motivo = motivoCategoria(
          item.categoriaId.value,
          TipoLancamento.despesa,
        );
        if (motivo != null) {
          recusarDespesa(motivo);
        } else if (leitura != null) {
          candidato(chave, veiculo, 'Despesa', leitura);
        }
      }
    }
    for (final item in conteudo.receitas) {
      final id = item.id.value;
      final veiculo = item.veiculoId.value;
      if (!veiculos.contains(veiculo)) continue;
      total++;
      final atual = receitasLocais[id];
      void recusarReceita(String motivo) => recusar(
        'r:$id',
        veiculo,
        'Receita',
        item.dataHora.value,
        null,
        motivo,
      );
      if (atual != null && !doEscopo(atual.issuer, atual.subject)) {
        recusarReceita('Identificador já em uso neste aparelho.');
      } else if (atual != null && atual.veiculoId != veiculo) {
        recusarReceita(
          'Identificador já pertence a outro veículo neste aparelho.',
        );
      } else if (atual == null || substituir) {
        final motivo = motivoCategoria(
          item.categoriaId.value,
          TipoLancamento.receita,
        );
        if (motivo != null) recusarReceita(motivo);
      }
    }
    for (final MapEntry(:key, :value) in iniciaisTrocados.entries) {
      final local = leituras[key];
      if (local == null ||
          local.km == value ||
          local.excluidoEm != null ||
          !doEscopo(local.issuer, local.subject)) {
        continue;
      }
      candidatos.add((
        chave: 'v1:$key',
        veiculo: local.veiculoId,
        origem: 'Leitura inicial',
        data: local.dataHora,
        km: value,
        corrige: local.motivoCorrecao != null,
      ));
    }
    candidatos.sort((a, b) {
      final porData = a.data.compareTo(b.data);
      if (porData != 0) return porData;
      final porKm = a.km.compareTo(b.km);
      return porKm != 0 ? porKm : a.chave.compareTo(b.chave);
    });
    for (final c in candidatos) {
      final motivo = conflitoDeOrdem(c.veiculo, c.data, c.km, c.corrige);
      if (motivo != null) {
        recusar(c.chave, c.veiculo, c.origem, c.data, c.km, motivo);
      }
    }
    // Estado final efetivo de manutenções no escopo atual, diferenciando
    // registros mantidos, substituídos e importados (excluindo outras contas e
    // registros já recusados).
    final manutencoesFinais =
        <String, ({String veiculoId, _DestinoRegistro destino})>{
          for (final m in existentes.values)
            if (doEscopo(m.issuer, m.subject))
              m.id: (veiculoId: m.veiculoId, destino: _DestinoRegistro.mantido),
        };
    for (final item in conteudo.manutencoes) {
      final id = item.id.value;
      final veiculo = item.veiculoId.value;
      if (!veiculos.contains(veiculo) || recusados.containsKey('m:$id')) {
        continue;
      }
      final atual = existentes[id];
      if (atual != null && !doEscopo(atual.issuer, atual.subject)) continue;
      if (atual == null) {
        manutencoesFinais[id] = (
          veiculoId: veiculo,
          destino: _DestinoRegistro.importado,
        );
      } else if (substituir) {
        manutencoesFinais[id] = (
          veiculoId: veiculo,
          destino: _DestinoRegistro.substituido,
        );
      }
    }

    // Fase 1 de lembretes: valida escopo, veículo e regras semânticas de cada
    // item do backup ANTES de compor o estado final efetivo, evitando que um
    // registro recusado polua vínculos ou conflitos de unicidade.
    final lembretesValidosSemanticamente =
        <String, ({LembretesCompanion item, _DestinoRegistro destino})>{};
    for (final item in conteudo.lembretes) {
      final id = item.id.value;
      final veiculo = item.veiculoId.value;
      total++;
      final atual = lembretesExistentes[id];
      final data = item.dataAlvo.value;
      final km = item.odometroAlvoKm.value;
      void recusarLembrete(String motivo) =>
          recusar('lem:$id', veiculo, 'Lembrete', data, km, motivo);

      if (atual != null && !doEscopo(atual.issuer, atual.subject)) {
        recusarLembrete('Identificador já em uso neste aparelho.');
        continue;
      }
      if (!veiculos.contains(veiculo)) {
        recusarLembrete('Veículo vinculado não está disponível nesta garagem.');
        continue;
      }
      if (atual != null && atual.veiculoId != veiculo) {
        recusarLembrete(
          'Identificador já pertence a outro veículo neste aparelho.',
        );
        continue;
      }

      // Validação semântica dos campos do lembrete (apresentada na prévia D-R1).
      final titulo = item.titulo.value;
      final horaMinutos = item.horaNotificacaoMinutos.value;
      final odometroConclusaoKm = item.odometroConclusaoKm.value;
      final antecedenciaDias = item.antecedenciaDias.value;
      final antecedenciaKm = item.antecedenciaKm.value;
      final recorrenciaDias = item.recorrenciaDias.value;
      final recorrenciaMeses = item.recorrenciaMeses.value;
      final recorrenciaKm = item.recorrenciaKm.value;
      final categoria = item.categoriaManutencao.value;
      if (titulo.trim().isEmpty) {
        recusarLembrete('Título do lembrete não informado.');
        continue;
      }
      if (data == null && km == null) {
        recusarLembrete('Lembrete sem data-alvo e sem quilometragem-alvo.');
        continue;
      }
      if (horaMinutos < 0 || horaMinutos > 1439) {
        recusarLembrete('Horário de notificação inválido.');
        continue;
      }
      if ((km != null && km < 0) ||
          (odometroConclusaoKm != null && odometroConclusaoKm < 0)) {
        recusarLembrete('Quilometragem negativa no lembrete.');
        continue;
      }
      if ((antecedenciaDias != null && antecedenciaDias < 1) ||
          (antecedenciaKm != null && antecedenciaKm < 1)) {
        recusarLembrete('Antecedência inválida no lembrete.');
        continue;
      }
      if ((recorrenciaDias != null && recorrenciaDias < 1) ||
          (recorrenciaMeses != null && recorrenciaMeses < 1) ||
          (recorrenciaKm != null && recorrenciaKm < 1)) {
        recusarLembrete('Recorrência inválida no lembrete.');
        continue;
      }
      if (categoria != null && CategoriaManutencao.porNome(categoria) == null) {
        recusarLembrete('Categoria de manutenção inválida.');
        continue;
      }

      final destino = atual == null
          ? _DestinoRegistro.importado
          : (substituir
                ? _DestinoRegistro.substituido
                : _DestinoRegistro.mantido);
      lembretesValidosSemanticamente[id] = (item: item, destino: destino);
    }

    // Fase 2: compõe o estado final efetivo de lembretes diferenciando
    // registros locais mantidos, substituídos e importados.
    final lembretesFinais =
        <
          String,
          ({
            String veiculoId,
            DateTime? excluidoEm,
            String? origemId,
            _DestinoRegistro destino,
          })
        >{
          for (final l in lembretesExistentes.values)
            if (doEscopo(l.issuer, l.subject))
              l.id: (
                veiculoId: l.veiculoId,
                excluidoEm: l.excluidoEm,
                origemId: l.lembreteOrigemId,
                destino: _DestinoRegistro.mantido,
              ),
        };
    for (final entry in lembretesValidosSemanticamente.entries) {
      final id = entry.key;
      final item = entry.value.item;
      final destino = entry.value.destino;
      if (destino == _DestinoRegistro.importado ||
          destino == _DestinoRegistro.substituido) {
        lembretesFinais[id] = (
          veiculoId: item.veiculoId.value,
          excluidoEm: item.excluidoEm.value,
          origemId: item.lembreteOrigemId.value,
          destino: destino,
        );
      }
    }

    // Mapeia origens com múltiplos sucessores ativos no estado final efetivo.
    final ativosPorOrigem = <String, List<String>>{};
    for (final entry in lembretesFinais.entries) {
      final l = entry.value;
      if (l.excluidoEm != null || l.origemId == null) continue;
      (ativosPorOrigem[l.origemId!] ??= []).add(entry.key);
    }

    // Fase 3: valida vínculos e unicidade de sucessor ativo considerando os
    // registros efetivamente resultantes da restauração:
    // - registros mantidos utilizam seus vínculos locais;
    // - registros substituídos e importados utilizam os vínculos que serão
    //   efetivamente gravados;
    // - nenhum vínculo inválido é permitido no estado final.
    for (final entry in lembretesValidosSemanticamente.entries) {
      final id = entry.key;
      final item = entry.value.item;
      final destino = entry.value.destino;
      final local = lembretesExistentes[id];
      final usarLocal = destino == _DestinoRegistro.mantido && local != null;

      final veiculo = usarLocal ? local.veiculoId : item.veiculoId.value;
      final data = usarLocal ? local.dataAlvo : item.dataAlvo.value;
      final km = usarLocal ? local.odometroAlvoKm : item.odometroAlvoKm.value;
      final manutencaoOrigem = usarLocal
          ? local.manutencaoOrigemId
          : item.manutencaoOrigemId.value;
      final manutencaoConclusao = usarLocal
          ? local.manutencaoConclusaoId
          : item.manutencaoConclusaoId.value;
      final origem = usarLocal
          ? local.lembreteOrigemId
          : item.lembreteOrigemId.value;
      final excluidoEm = usarLocal ? local.excluidoEm : item.excluidoEm.value;

      void recusarLembrete(String motivo) =>
          recusar('lem:$id', veiculo, 'Lembrete', data, km, motivo);

      if (manutencaoOrigem != null) {
        final alvo = manutencoesFinais[manutencaoOrigem];
        if (alvo == null || alvo.veiculoId != veiculo) {
          recusarLembrete(
            'A manutenção de origem vinculada não pertence a este veículo ou conta.',
          );
          continue;
        }
      }
      if (manutencaoConclusao != null) {
        final alvo = manutencoesFinais[manutencaoConclusao];
        if (alvo == null || alvo.veiculoId != veiculo) {
          recusarLembrete(
            'A manutenção de conclusão vinculada não pertence a este veículo ou conta.',
          );
          continue;
        }
      }
      if (origem != null) {
        if (origem == id) {
          recusarLembrete(
            'O lembrete não pode referenciar a si mesmo como origem.',
          );
          continue;
        }
        final alvoOrigem = lembretesFinais[origem];
        if (alvoOrigem == null || alvoOrigem.veiculoId != veiculo) {
          recusarLembrete(
            'O lembrete de origem vinculado não pertence a este veículo ou conta.',
          );
          continue;
        }
        final sucessores = ativosPorOrigem[origem];
        if (excluidoEm == null && sucessores != null && sucessores.length > 1) {
          recusarLembrete(
            'Já existe outro lembrete sucessor ativo para a mesma origem neste aparelho.',
          );
          continue;
        }
      }
    }
    final lista = [...recusadosPosto, ...recusados.values]
      ..sort(
        (a, b) =>
            (a.dataHora ?? DateTime(0)).compareTo(b.dataHora ?? DateTime(0)),
      );
    final resultado = (
      novos: 0,
      recusados: lista,
      validos: total - recusados.length,
    );
    // Com qualquer recusa a restauração é bloqueada: não se grava nada.
    if (lista.isNotEmpty) return resultado;

    // Ordem exigida pelos gatilhos: categorias → despesas/receitas → leituras.
    for (final item in conteudo.categoriasFinanceiras) {
      await gravarEm(
        _banco.categoriasFinanceiras,
        item.copyWith(issuer: issuer, subject: subject),
        atualizar: categoriasLocais[item.id.value],
      );
    }
    for (final item in conteudo.manutencoes) {
      final id = item.id.value;
      if (!veiculos.contains(item.veiculoId.value)) continue;
      await gravarEm(
        _banco.manutencoes,
        conta: true,
        item.copyWith(issuer: issuer, subject: subject),
        atualizar: existentes[id],
      );
    }
    for (final item in conteudo.abastecimentos) {
      final id = item.id.value;
      if (!veiculos.contains(item.veiculoId.value)) continue;
      await gravarEm(
        _banco.abastecimentos,
        conta: true,
        item.copyWith(
          issuer: issuer,
          subject: subject,
          postoId: Value(destinoPosto[item.postoId.value]),
        ),
        atualizar: abastecimentos[id],
      );
    }
    for (final item in conteudo.despesas) {
      if (!veiculos.contains(item.veiculoId.value)) continue;
      await gravarEm(
        _banco.despesas,
        conta: true,
        item.copyWith(issuer: issuer, subject: subject),
        atualizar: despesasLocais[item.id.value],
      );
    }
    for (final item in conteudo.receitas) {
      if (!veiculos.contains(item.veiculoId.value)) continue;
      await gravarEm(
        _banco.receitas,
        conta: true,
        item.copyWith(issuer: issuer, subject: subject),
        atualizar: receitasLocais[item.id.value],
      );
    }
    for (final item in conteudo.leituras) {
      final id = item.id.value;
      if (!veiculos.contains(item.veiculoId.value)) continue;
      await gravarEm(
        _banco.leiturasOdometro,
        // A leitura de abastecimento ou manutenção já é contada com ele.
        conta: item.origem.value == OrigemLeitura.avulsa.name,
        item.copyWith(issuer: issuer, subject: subject),
        atualizar: leituras[id],
      );
    }
    for (final item in conteudo.lembretes) {
      final id = item.id.value;
      if (!veiculos.contains(item.veiculoId.value)) continue;
      final local = lembretesExistentes[id];
      // Revisão é metadado técnico local, fora do formato 4. Lembrete novo
      // nasce na revisão 1 (nunca existiu neste aparelho: lembretes não são
      // apagados fisicamente, logo não há autorização nativa prévia). Lembrete
      // local preservado não muda. Substituição só abre revisão nova se a
      // vigência (critérios, conclusão ou exclusão) realmente mudou.
      final mudouVigencia =
          local != null &&
          (local.dataAlvo != item.dataAlvo.value ||
              local.horaNotificacaoMinutos !=
                  item.horaNotificacaoMinutos.value ||
              local.odometroAlvoKm != item.odometroAlvoKm.value ||
              local.antecedenciaDias != item.antecedenciaDias.value ||
              local.antecedenciaKm != item.antecedenciaKm.value ||
              (local.excluidoEm == null) != (item.excluidoEm.value == null) ||
              (local.concluidoEm == null) != (item.concluidoEm.value == null));
      await gravarEm(
        _banco.lembretes,
        conta: true,
        item.copyWith(
          issuer: issuer,
          subject: subject,
          // `replace` regrava coluna ausente com o padrão (1): preservar a
          // revisão exige valor explícito. Só lembrete novo usa o padrão.
          revisaoCriterios: local == null
              ? const Value.absent()
              : Value(
                  mudouVigencia
                      ? local.revisaoCriterios + 1
                      : local.revisaoCriterios,
                ),
        ),
        atualizar: local,
      );
    }
    return (novos: novos, recusados: lista, validos: total);
  }

  static String _nomeVeiculo(
    String? apelido,
    String? modelo,
    String? placa,
    String id,
  ) {
    for (final t in [apelido, modelo, placa]) {
      if (t != null && t.trim().isNotEmpty) return t.trim();
    }
    return 'Veículo sem nome';
  }

  /// A leitura local já está ligada a um lançamento que não é [id].
  static bool _ligadaAOutro(LeituraLinha? local, String id) {
    final vinculo =
        local?.abastecimentoId ?? local?.manutencaoId ?? local?.despesaId;
    return vinculo != null && vinculo != id;
  }

  static String _km(int km) => '${formatarDecimal(km, 0)} km';

  static String _dia(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';
}

/// Campos de um item do arquivo, com tipos conferidos.
class _Registro {
  _Registro(this._item, Set<String> ids) : id = _texto(_item['id']) {
    exigir(id.isNotEmpty && ids.add(id));
  }

  final Map<String, dynamic> _item;
  final String id;

  static String _texto(Object? valor) =>
      valor is String ? valor : throw const BackupInvalido();

  void exigir(bool condicao) {
    if (!condicao) throw const BackupInvalido();
  }

  T campo<T>(String nome) {
    final valor = _item[nome];
    if (valor is! T) throw const BackupInvalido();
    return valor;
  }

  DateTime data(String nome) => _data(campo<int>(nome));

  DateTime? dataOpcional(String nome) {
    final segundos = campo<int?>(nome);
    return segundos == null ? null : _data(segundos);
  }

  DateTime _data(int segundos) {
    exigir(segundos >= 0 && segundos <= 253402300799);
    return DateTime.fromMillisecondsSinceEpoch(segundos * 1000);
  }
}

enum _DestinoRegistro { mantido, substituido, importado }
