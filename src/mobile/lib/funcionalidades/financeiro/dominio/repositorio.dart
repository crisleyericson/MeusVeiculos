import '../../veiculos/dominio/veiculo.dart';
import 'categorias.dart';
import 'lancamentos.dart';

/// Contrato de persistência do módulo financeiro.
///
/// Só a interface existe nesta etapa: a implementação real (Drift, transação
/// única com a leitura de odômetro vinculada, escopo por conta e veículo) é da
/// Etapa B. Os testes usam um fake em memória que vive em `test/`.
///
/// Erros esperados (mesmos tipos dos demais módulos):
/// - `RegistroInvalido`: regra de negócio não atendida (mensagem exibível);
/// - `OdometroRecusado`: leitura incoerente com o histórico.
abstract interface class FinanceiroRepositorio {
  /// Última leitura de odômetro do veículo, só para a dica do formulário.
  Future<int?> ultimoKm(String veiculoId);

  /// Do mais recente ao mais antigo, sem excluídas.
  Future<List<Despesa>> listarDespesas(String veiculoId);
  Future<List<Receita>> listarReceitas(String veiculoId);

  /// Devolve o id. Com [id], edita o lançamento existente.
  Future<String> salvarDespesa(
    String veiculoId,
    DadosDespesa dados, {
    String? id,
  });
  Future<String> salvarReceita(
    String veiculoId,
    DadosReceita dados, {
    String? id,
  });

  Future<void> excluirDespesa(String id);
  Future<void> desfazerExclusaoDespesa(String id);
  Future<void> excluirReceita(String id);
  Future<void> desfazerExclusaoReceita(String id);

  /// Personalizadas da conta, ativas e arquivadas, dos dois tipos.
  Future<List<CategoriaPersonalizada>> listarCategorias();

  /// Valida o nome (`validarNomeCategoria`) e devolve a categoria criada.
  Future<CategoriaPersonalizada> criarCategoria(
    TipoLancamento tipo,
    String nome,
  );
  Future<CategoriaPersonalizada> renomearCategoria(String id, String nome);
  Future<void> arquivarCategoria(String id);
  Future<void> reativarCategoria(String id);

  /// Ajuste da data da leitura inicial sugerido pelo diálogo de conflito.
  Future<void> ajustarDataLeituraInicial(String veiculoId, DateTime dataHora);
}

/// Veículo preenchido automaticamente no cadastro: o [idAtivo] (selecionado no
/// Início) se estiver entre os ativos; senão o principal; senão o primeiro
/// ativo. Nulo sem veículos ativos.
Veiculo? veiculoPadrao(Iterable<Veiculo> veiculos, {String? idAtivo}) {
  final ativos = veiculos.where((v) => v.ativo).toList();
  if (ativos.isEmpty) return null;
  return ativos.where((v) => v.id == idAtivo).firstOrNull ??
      ativos.where((v) => v.principal).firstOrNull ??
      ativos.first;
}
