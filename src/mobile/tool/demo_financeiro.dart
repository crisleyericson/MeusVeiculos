// Ambiente de demonstração isolado (Etapa A2): componentes financeiros contra
// um repositório EM MEMÓRIA com dados fictícios. Não usa banco, backup nem
// as telas oficiais e não é referenciado por `lib/`.
//
// Executar no emulador: flutter run -d emulator-5554 -t tool/demo_financeiro.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/apresentacao/categorias_ui.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/apresentacao/extrato_page.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/apresentacao/formulario_financeiro_page.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/extrato.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/apresentacao/cartoes_financeiros.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/indicadores_financeiros.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/periodo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';
import 'package:meus_veiculos/nucleo/visual/tema.dart';

import '../test/funcionalidades/financeiro/repositorio_fake.dart';

const _carro = Veiculo(id: 'v1', ativo: true, principal: true, apelido: 'Fit');
const _moto = Veiculo(id: 'v2', ativo: true, principal: false, apelido: 'Moto');
const _veiculos = [_carro, _moto];

DateTime _d(int m, int d, [int h = 10]) => DateTime(2026, m, d, h);

final _repo = _semear();

RepositorioFake _semear() {
  final r = RepositorioFake(
    leituras: [
      Leitura(
        id: 'l2',
        dataHora: _d(12, 20),
        km: 52300,
        origem: OrigemLeitura.avulsa,
      ),
      Leitura(
        id: 'l1',
        dataHora: _d(12, 1),
        km: 51500,
        origem: OrigemLeitura.avulsa,
      ),
    ],
  );
  var n = 0;
  void desp(int m, int d, CategoriaFinanceira c, int v, {String? lugar}) =>
      r.despesas.add(
        Despesa(
          id: 'dx${n++}',
          veiculoId: 'v1',
          dataHora: _d(m, d),
          categoria: c,
          valorCentavos: v,
          estabelecimento: lugar,
        ),
      );
  void rec(int m, int d, CategoriaFinanceira c, int v) => r.receitas.add(
    Receita(
      id: 'rx${n++}',
      veiculoId: 'v1',
      dataHora: _d(m, d),
      categoria: c,
      valorCentavos: v,
    ),
  );
  desp(12, 3, CategoriaDespesa.seguro, 18990, lugar: 'Seguradora Exemplo');
  desp(12, 9, CategoriaDespesa.pedagios, 8250);
  desp(12, 12, CategoriaDespesa.lavagem, 4500, lugar: 'Lava-rápido Exemplo');
  desp(12, 18, CategoriaDespesa.ipva, 62000);
  desp(11, 5, CategoriaDespesa.estacionamento, 3200);
  desp(11, 20, CategoriaDespesa.multas, 13000);
  desp(10, 8, CategoriaDespesa.seguro, 18990);
  rec(12, 5, CategoriaReceita.entregas, 142000);
  rec(12, 16, CategoriaReceita.reembolsos, 15000);
  rec(11, 14, CategoriaReceita.entregas, 98000);
  rec(10, 21, CategoriaReceita.entregas, 87000);
  return r;
}

List<Abastecimento> get _abastecimentos => [
  for (final (i, m) in [(1, 10), (2, 11), (3, 12)])
    Abastecimento(
      id: 'a$i',
      veiculoId: 'v1',
      posto: 'Posto Exemplo',
      dataHora: _d(m, i * 6),
      km: 50000 + i * 700,
      combustivel: Combustivel.etanol,
      quantidadeMilesimos: 30000,
      precoMilesimos: 4500,
      totalCentavos: 13500,
      tanqueCheio: true,
    ),
];

List<Manutencao> get _manutencoes => [
  Manutencao(
    id: 'm1',
    veiculoId: 'v1',
    dataHora: _d(12, 8),
    km: 52000,
    tipo: TipoManutencao.preventiva,
    categoria: CategoriaManutencao.oleo,
    totalCentavos: 31000,
  ),
];

Future<List<ItemExtrato>> _carregarExtrato() async => montarExtrato(
  abastecimentos: _abastecimentos,
  manutencoes: _manutencoes,
  despesas: await _repo.listarDespesas('v1'),
  receitas: await _repo.listarReceitas('v1'),
);

void main() => runApp(const _Demo());

class _Demo extends StatelessWidget {
  const _Demo();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Demo financeiro (fictício)',
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    theme: Visual.tema,
    home: const _Menu(),
  );
}

class _Menu extends StatelessWidget {
  const _Menu();

  Future<void> _ir(BuildContext c, Widget p) =>
      Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => p));

  @override
  Widget build(BuildContext context) {
    DateTime agora() => DateTime(2026, 12, 22, 9, 5);
    final itens = <(String, Widget Function())>[
      (
        'Registrar despesa',
        () => FormularioFinanceiroPage(
          repositorio: _repo,
          tipo: TipoLancamento.despesa,
          veiculos: _veiculos,
          idVeiculoAtivo: 'v1',
          agora: agora,
        ),
      ),
      (
        'Registrar receita',
        () => FormularioFinanceiroPage(
          repositorio: _repo,
          tipo: TipoLancamento.receita,
          veiculos: _veiculos,
          idVeiculoAtivo: 'v1',
          agora: agora,
        ),
      ),
      (
        'Gerenciar categorias',
        () => GerenciarCategoriasPage(repositorio: _repo),
      ),
      (
        'Histórico financeiro',
        () => ExtratoFinanceiroPage(
          carregar: _carregarExtrato,
          veiculos: _veiculos,
          idVeiculoInicial: 'v1',
          agora: agora,
        ),
      ),
      ('Relatório financeiro', () => const _Relatorio()),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Demo financeiro (dados fictícios)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (rotulo, pagina) in itens)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FilledButton(
                key: Key('demo_$rotulo'),
                onPressed: () => _ir(context, pagina()),
                child: Text(rotulo),
              ),
            ),
        ],
      ),
    );
  }
}

class _Relatorio extends StatelessWidget {
  const _Relatorio();

  @override
  Widget build(BuildContext context) => FutureBuilder<RelatorioFinanceiro>(
    future: () async {
      final dados = DadosFinanceiros(
        abastecimentos: _abastecimentos,
        manutencoes: _manutencoes,
        leituras: _repo.leituras,
        despesas: await _repo.listarDespesas('v1'),
        receitas: await _repo.listarReceitas('v1'),
      );
      return montarRelatorioFinanceiro(
        dados,
        Periodo.mensal(2026, 12),
        DateTime(2026, 12, 22, 9, 5),
      );
    }(),
    builder: (context, s) => Scaffold(
      appBar: AppBar(title: const Text('Relatório financeiro')),
      body: s.hasData
          ? SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: PainelFinanceiro(relatorio: s.data!),
            )
          : const Center(child: CircularProgressIndicator()),
    ),
  );
}
