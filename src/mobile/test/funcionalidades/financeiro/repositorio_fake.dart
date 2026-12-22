import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/repositorio.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

/// Repositório em memória só para testes: não é uma implementação de
/// persistência (essa é da Etapa B). Aplica as mesmas regras de domínio.
class RepositorioFake implements FinanceiroRepositorio {
  RepositorioFake({List<Leitura>? leituras}) : leituras = leituras ?? [];

  /// Do mais recente ao mais antigo.
  final List<Leitura> leituras;
  final List<Despesa> despesas = [];
  final List<Receita> receitas = [];
  final Set<String> excluidos = {};
  final List<CategoriaPersonalizada> categorias = [];

  /// Veículo e dados recebidos em cada gravação, na ordem.
  final List<({String veiculoId, Object dados, String? id})> gravacoes = [];
  DateTime? dataInicialAjustada;
  var _seq = 0;

  @override
  Future<int?> ultimoKm(String veiculoId) async => leituras.firstOrNull?.km;

  @override
  Future<List<Despesa>> listarDespesas(String veiculoId) async => [
    for (final d in despesas)
      if (d.veiculoId == veiculoId && !excluidos.contains(d.id)) d,
  ];

  @override
  Future<List<Receita>> listarReceitas(String veiculoId) async => [
    for (final r in receitas)
      if (r.veiculoId == veiculoId && !excluidos.contains(r.id)) r,
  ];

  @override
  Future<String> salvarDespesa(
    String veiculoId,
    DadosDespesa dados, {
    String? id,
  }) async {
    final anterior = despesas.where((d) => d.id == id).firstOrNull;
    final erro = validarDespesa(dados, anterior: anterior?.categoria);
    if (erro != null) throw RegistroInvalido(erro);
    final km = dados.km;
    if (km != null && dados.motivoCorrecao == null) {
      final conflito = avaliarLeitura(leituras, km, dados.dataHora);
      if (conflito != null) throw conflito;
    }
    final novoId = id ?? 'd${++_seq}';
    despesas.removeWhere((d) => d.id == novoId);
    despesas.add(
      Despesa(
        id: novoId,
        veiculoId: veiculoId,
        dataHora: dados.dataHora,
        categoria: dados.categoria,
        valorCentavos: dados.valorCentavos,
        descricao: dados.descricao,
        km: km,
        forma: dados.forma,
        estabelecimento: dados.estabelecimento,
        observacao: dados.observacao,
        motivoCorrecao: dados.motivoCorrecao,
      ),
    );
    gravacoes.add((veiculoId: veiculoId, dados: dados, id: id));
    return novoId;
  }

  @override
  Future<String> salvarReceita(
    String veiculoId,
    DadosReceita dados, {
    String? id,
  }) async {
    final anterior = receitas.where((r) => r.id == id).firstOrNull;
    final erro = validarReceita(dados, anterior: anterior?.categoria);
    if (erro != null) throw RegistroInvalido(erro);
    final novoId = id ?? 'r${++_seq}';
    receitas.removeWhere((r) => r.id == novoId);
    receitas.add(
      Receita(
        id: novoId,
        veiculoId: veiculoId,
        dataHora: dados.dataHora,
        categoria: dados.categoria,
        valorCentavos: dados.valorCentavos,
        descricao: dados.descricao,
        forma: dados.forma,
        origem: dados.origem,
        observacao: dados.observacao,
      ),
    );
    gravacoes.add((veiculoId: veiculoId, dados: dados, id: id));
    return novoId;
  }

  @override
  Future<void> excluirDespesa(String id) async => excluidos.add(id);
  @override
  Future<void> desfazerExclusaoDespesa(String id) async => excluidos.remove(id);
  @override
  Future<void> excluirReceita(String id) async => excluidos.add(id);
  @override
  Future<void> desfazerExclusaoReceita(String id) async => excluidos.remove(id);

  @override
  Future<List<CategoriaPersonalizada>> listarCategorias() async => [
    ...categorias,
  ];

  @override
  Future<CategoriaPersonalizada> criarCategoria(
    TipoLancamento tipo,
    String nome,
  ) async {
    final erro = validarNomeCategoria(nome, tipo, categorias);
    if (erro != null) throw RegistroInvalido(erro);
    final c = CategoriaPersonalizada(
      id: 'c${++_seq}',
      tipo: tipo,
      nome: nomeCategoriaGravado(nome),
    );
    categorias.add(c);
    return c;
  }

  @override
  Future<CategoriaPersonalizada> renomearCategoria(
    String id,
    String nome,
  ) async {
    final atual = categorias.firstWhere((c) => c.id == id);
    final erro = validarNomeCategoria(
      nome,
      atual.tipo,
      categorias,
      ignorarId: id,
    );
    if (erro != null) throw RegistroInvalido(erro);
    final nova = atual.copiaCom(nome: nomeCategoriaGravado(nome));
    categorias[categorias.indexOf(atual)] = nova;
    return nova;
  }

  void _ativa(String id, bool ativa) {
    final i = categorias.indexWhere((c) => c.id == id);
    categorias[i] = categorias[i].copiaCom(ativa: ativa);
  }

  @override
  Future<void> arquivarCategoria(String id) async => _ativa(id, false);
  @override
  Future<void> reativarCategoria(String id) async => _ativa(id, true);

  @override
  Future<void> ajustarDataLeituraInicial(
    String veiculoId,
    DateTime dataHora,
  ) async => dataInicialAjustada = dataHora;
}
