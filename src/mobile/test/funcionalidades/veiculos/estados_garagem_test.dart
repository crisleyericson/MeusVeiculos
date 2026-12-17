import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';

class _Fake implements VeiculoRepositorio {
  _Fake(this.ativos, this.inativos);
  final List<Object> ativos;
  final List<Object> inativos;
  var a = 0;
  var i = 0;
  Object _next(List<Object> values, int index) =>
      values[index < values.length ? index : values.length - 1];
  Future<List<Veiculo>> _read(List<Object> values, int index) async {
    final value = _next(values, index);
    if (value is Exception) throw value;
    return value as List<Veiculo>;
  }

  @override
  Future<List<Veiculo>> listarAtivos() => _read(ativos, a++);
  @override
  Future<List<Veiculo>> listarInativos() => _read(inativos, i++);
  @override
  Future<String> cadastrar(CadastroVeiculo c) async => 'id';
  @override
  Future<void> atualizar(String id, CadastroVeiculo c) async {}
  @override
  Future<void> definirPrincipal(String id) async {}
  @override
  Future<void> inativar(String id) async {}
  @override
  Future<void> recuperar(String id) async {}
}

const _v = Veiculo(id: 'v', ativo: false, principal: false);

void main() {
  test(
    'inativos percorre carregando, vazio, dados e erro sem mascarar falha',
    () async {
      final fake = _Fake(
        [<Veiculo>[]],
        [
          <Veiculo>[],
          [_v],
          Exception('falha'),
          [_v],
        ],
      );
      final c = ControladorInativos(fake);
      expect(c.estado, isA<InativosCarregando>());
      await Future<void>.delayed(Duration.zero);
      expect(c.estado, isA<InativosVazios>());
      await c.carregar();
      expect(c.estado, isA<InativosComDados>());
      await c.carregar();
      expect(c.estado, isA<InativosComErro>());
      await c.carregar();
      expect(c.estado, isA<InativosComDados>());
    },
  );

  test('garagem preserva erro até retry bem-sucedido', () async {
    final c = ControladorGaragem(
      _Fake([
        Exception('falha'),
        [_v],
      ], []),
    );
    await Future<void>.delayed(Duration.zero);
    expect(c.estado, isA<GaragemComErro>());
    await c.carregar();
    expect(c.estado, isA<GaragemComDados>());
  });
}
