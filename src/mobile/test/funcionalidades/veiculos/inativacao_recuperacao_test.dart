import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

class _RepositorioTeste implements VeiculoRepositorio {
  _RepositorioTeste(this.veiculos);
  List<Veiculo> veiculos;
  int inativacoes = 0;

  @override
  Future<String> cadastrar(CadastroVeiculo cadastro) async => 'novo';
  @override
  Future<void> atualizar(String id, CadastroVeiculo cadastro) async {}
  @override
  Future<void> definirPrincipal(String id) async {}
  @override
  Future<List<Veiculo>> listarAtivos() async =>
      veiculos.where((v) => v.ativo).toList();
  @override
  Future<List<Veiculo>> listarInativos() async =>
      veiculos.where((v) => !v.ativo).toList();
  @override
  Future<void> inativar(String id) async => inativacoes++;
  @override
  Future<void> recuperar(String id) async {}
}

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal repositorio;

  setUp(() {
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    repositorio = VeiculoRepositorioLocal(banco);
  });
  tearDown(() => banco.close());

  test('inativar remove ativo e principal, preserva identidade e recupera o mesmo registro', () async {
    final id = await repositorio.cadastrar(
      CadastroVeiculo(
        apelido: 'Meu carro',
        marca: 'Marca',
        modelo: 'Modelo',
        ano: 2024,
        odometroInicialKm: 100,
        placaNormalizada: 'ABC1234',
      ),
    );
    await repositorio.definirPrincipal(id);

    await repositorio.inativar(id);
    expect(await repositorio.listarAtivos(), isEmpty);
    final inativo = (await repositorio.listarInativos()).single;
    expect(inativo.id, id);
    expect(inativo.ativo, isFalse);
    expect(inativo.principal, isFalse);

    await repositorio.recuperar(id);
    final recuperado = (await repositorio.listarAtivos()).single;
    expect(recuperado.id, id);
    expect(recuperado.principal, isFalse);
  });

  test('inativar um id inexistente falha sem alterar registros', () async {
    final id = await repositorio.cadastrar(
      CadastroVeiculo(
        apelido: 'Carro',
        marca: 'Marca',
        modelo: 'Modelo',
        ano: 2024,
        odometroInicialKm: 0,
      ),
    );
    expect(() => repositorio.inativar('inexistente'), throwsStateError);
    expect((await repositorio.listarAtivos()).single.id, id);
  });

  testWidgets('cancelar confirmação não chama inativação', (tester) async {
    final fake = _RepositorioTeste([
      const Veiculo(id: 'id', ativo: true, principal: false, apelido: 'Carro'),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: DetalhesVeiculoPage(
          veiculo: fake.veiculos.single,
          repositorio: fake,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Inativar veículo'));
    await tester.pumpAndSettle();
    expect(find.text('Inativar veículo?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(fake.inativacoes, 0);
    expect(find.text('Inativar veículo?'), findsNothing);
  });
}
