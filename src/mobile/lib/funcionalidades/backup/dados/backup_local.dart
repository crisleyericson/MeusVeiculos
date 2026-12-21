import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Insertable, Table, TableInfo, Value;

import '../../../nucleo/armazenamento/banco_local.dart';
import '../../veiculos/dados/veiculo_repositorio_local.dart';
import '../../veiculos/dominio/registros.dart';
import '../../veiculos/dominio/veiculo_regras.dart';

const formatoBackup = 'meusveiculos-backup';

/// Formato 2 acrescenta combustíveis, leituras, abastecimentos e postos. O
/// formato 1 (app 1.1.0) continua aceito.
const versaoBackup = 2;
const tamanhoMaximoBackup = 5 * 1024 * 1024;

/// Arquivo que não pode ser restaurado. A mensagem pode ser exibida.
class BackupInvalido implements Exception {
  const BackupInvalido([
    this.mensagem = 'Este arquivo não é um backup válido.',
  ]);
  final String mensagem;
}

/// Contagens de uma restauração (prévia ou efetivada).
class ResumoRestauracao {
  const ResumoRestauracao({
    required this.adicionados,
    required this.substituidos,
    required this.mantidos,
    required this.ignorados,
    this.registrosNovos = 0,
    this.descartados = 0,
  });

  /// Abastecimentos e leituras avulsas acrescentados.
  final int registrosNovos;

  /// Lançamentos do arquivo deixados de fora por contrariar a ordem do
  /// odômetro já registrado.
  final int descartados;

  final int adicionados;
  final int substituidos;

  /// Já existiam e ficaram como estavam.
  final int mantidos;

  /// Conflito de placa ou registro que não pertence à garagem aberta.
  final int ignorados;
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
  });

  final int versao;
  final List<VeiculosCompanion> veiculos;
  final List<VeiculoCombustiveisCompanion> combustiveis;
  final List<LeiturasOdometroCompanion> leituras;
  final List<AbastecimentosCompanion> abastecimentos;
  final List<PostosCompanion> postos;
}

/// Exporta e restaura somente a garagem do escopo do repositório. O arquivo
/// não leva identificadores de conta.
class BackupLocal {
  BackupLocal(this._repositorio);

  final VeiculoRepositorioLocal _repositorio;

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
    final leituras =
        (await (_banco.select(
              _banco.leiturasOdometro,
            )..where((t) => _repositorio.escopoDe(t.issuer, t.subject))).get())
            .where((l) => ids.contains(l.veiculoId));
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

    final leituras = _lista(dados, 'leituras', (r) {
      final km = r.campo<int>('km');
      final origem = r.campo<String>('origem');
      final abastecimento = r.campo<String?>('abastecimentoId');
      r.exigir(
        km >= 0 &&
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

  /// Nunca apaga. Grava tudo ou nada.
  Future<ResumoRestauracao> restaurar(
    ConteudoBackup conteudo, {
    bool substituir = false,
  }) => _aplicar(conteudo, substituir: substituir, gravar: true);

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

    var adicionados = 0, substituidos = 0, mantidos = 0, ignorados = 0;
    final aceitos = {...idsDoEscopo};
    final substituidosV1 = <String, int?>{};
    for (final registro in conteudo.veiculos) {
      final id = registro.id.value;
      final existe = idsDoEscopo.contains(id);
      final placa = registro.placaNormalizada.value;
      if (idsDeOutros.contains(id)) {
        ignorados++;
        continue;
      }
      if (existe && !substituir) {
        mantidos++;
        continue;
      }
      if (placa != null && (donoDaPlaca[placa] ?? id) != id) {
        ignorados++;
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

    final aplicados = await _aplicarRegistros(
      conteudo,
      aceitos,
      substituir: substituir,
      gravar: gravar,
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
      ignorados: ignorados,
      registrosNovos: aplicados.novos,
      descartados: aplicados.descartados,
    );
  });

  /// Mescla os registros dos veículos aceitos. Devolve quantos lançamentos são
  /// novos.
  Future<({int novos, int descartados})> _aplicarRegistros(
    ConteudoBackup conteudo,
    Set<String> veiculos, {
    required bool substituir,
    required bool gravar,
  }) async {
    var novos = 0;
    var descartados = 0;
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

    // Ordem do odômetro (mesma regra do lançamento manual): leituras novas que
    // contrariam o histórico existente ficam de fora, sem tocar no restante.
    final historico = <String, List<({DateTime data, int km, bool corrige})>>{};
    for (final l in await _banco.select(_banco.leiturasOdometro).get()) {
      if (l.excluidoEm != null || !doEscopo(l.issuer, l.subject)) continue;
      (historico[l.veiculoId] ??= []).add((
        data: l.dataHora,
        km: l.km,
        corrige: l.motivoCorrecao != null,
      ));
    }
    bool ordemValida(
      Value<String> veiculo,
      DateTime data,
      int km,
      bool corrige,
    ) {
      final lista = historico[veiculo.value] ?? [];
      final ordenada = [...lista]..sort((a, b) => a.data.compareTo(b.data));
      final anterior = ordenada.where((l) => !l.data.isAfter(data)).lastOrNull;
      final posterior = ordenada.where((l) => l.data.isAfter(data)).firstOrNull;
      final maximo = posterior != null && !posterior.corrige
          ? posterior.km
          : null;
      final ok =
          corrige ||
          !((anterior != null && km < anterior.km) ||
              (maximo != null && km > maximo));
      if (ok) {
        (historico[veiculo.value] ??= []).add((
          data: data,
          km: km,
          corrige: corrige,
        ));
      }
      return ok;
    }

    final leituraDoAbastecimento = {
      for (final l in conteudo.leituras)
        if (l.abastecimentoId.value != null) l.abastecimentoId.value!: l,
    };

    final abastecimentos = {
      for (final a in await _banco.select(_banco.abastecimentos).get()) a.id: a,
    };
    final abastecimentosAceitos = <String>{};
    for (final item in conteudo.abastecimentos) {
      final id = item.id.value;
      final atual = abastecimentos[id];
      if (!veiculos.contains(item.veiculoId.value) ||
          (atual != null && !doEscopo(atual.issuer, atual.subject))) {
        continue;
      }
      final propria = leituraDoAbastecimento[id];
      if (atual == null &&
          propria != null &&
          !ordemValida(
            item.veiculoId,
            propria.dataHora.value,
            propria.km.value,
            propria.motivoCorrecao.value != null,
          )) {
        descartados++;
        continue;
      }
      abastecimentosAceitos.add(id);
      await gravarEm(
        _banco.abastecimentos,
        conta: true,
        item.copyWith(
          issuer: issuer,
          subject: subject,
          postoId: Value(destinoPosto[item.postoId.value]),
        ),
        atualizar: atual,
      );
    }

    final leituras = {
      for (final l in await _banco.select(_banco.leiturasOdometro).get())
        l.id: l,
    };
    for (final item in conteudo.leituras) {
      final id = item.id.value;
      final atual = leituras[id];
      final abastecimento = item.abastecimentoId.value;
      if (!veiculos.contains(item.veiculoId.value) ||
          (abastecimento != null &&
              !abastecimentosAceitos.contains(abastecimento)) ||
          (atual != null && !doEscopo(atual.issuer, atual.subject))) {
        continue;
      }
      if (atual == null &&
          abastecimento == null &&
          !ordemValida(
            item.veiculoId,
            item.dataHora.value,
            item.km.value,
            item.motivoCorrecao.value != null,
          )) {
        descartados++;
        continue;
      }
      await gravarEm(
        _banco.leiturasOdometro,
        // A leitura de um abastecimento já é contada com ele.
        conta: item.origem.value == OrigemLeitura.avulsa.name,
        item.copyWith(issuer: issuer, subject: subject),
        atualizar: atual,
      );
    }
    return (novos: novos, descartados: descartados);
  }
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
