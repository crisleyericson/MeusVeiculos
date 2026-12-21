import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';

class _RepositorioTeste implements VeiculoRepositorio {
  _RepositorioTeste(this.veiculos);
  final List<Veiculo> veiculos;
  int definicoes = 0;

  @override
  Future<void> atualizar(String id, CadastroVeiculo cadastro) async {}

  @override
  Future<void> definirPrincipal(String id) async => definicoes++;

  @override
  Future<List<Veiculo>> listarInativos() async => <Veiculo>[];

  @override
  Future<void> inativar(String id) async {}

  @override
  Future<void> recuperar(String id) async {}

  @override
  Future<List<Veiculo>> listarAtivos() async => veiculos;

  @override
  Future<String> cadastrar(CadastroVeiculo cadastro) async => 'novo';
}

void main() {
  testWidgets('formata placa antiga como na garagem', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DetalhesVeiculoPage(
          veiculo: Veiculo(
            id: 'id',
            ativo: true,
            principal: false,
            placaNormalizada: 'ABC1234',
          ),
        ),
      ),
    );

    expect(find.textContaining('ABC-1234'), findsOneWidget);
  });

  testWidgets('abre edição e retorna o cadastro atualizado', (tester) async {
    final repositorio = _RepositorioTeste(const [
      Veiculo(
        id: 'id',
        ativo: true,
        principal: false,
        apelido: 'Original',
        marca: 'Marca',
        modelo: 'Modelo',
        ano: 2024,
        odometroInicialKm: 100,
        placaNormalizada: 'ABC1234',
      ),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: DetalhesVeiculoPage(
          veiculo: repositorio.veiculos.single,
          repositorio: repositorio,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Editar'));
    await tester.pumpAndSettle();
    expect(find.text('Editar veículo'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Salvar veículo'), findsOneWidget);
  });

  testWidgets('confirma substituição do principal e permite cancelar', (
    tester,
  ) async {
    final repositorio = _RepositorioTeste([
      const Veiculo(id: 'atual', ativo: true, principal: true),
      const Veiculo(id: 'novo', ativo: true, principal: false),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: DetalhesVeiculoPage(
          veiculo: repositorio.veiculos[1],
          repositorio: repositorio,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Definir como principal'));
    await tester.pumpAndSettle();
    expect(find.text('Substituir veículo principal?'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Substituir veículo principal?'), findsNothing);
    expect(repositorio.definicoes, 0);

    await tester.tap(find.byTooltip('Definir como principal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Definir como principal'));
    await tester.pumpAndSettle();
    expect(repositorio.definicoes, 1);
  });
}
