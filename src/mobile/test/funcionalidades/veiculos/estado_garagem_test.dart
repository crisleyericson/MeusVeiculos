import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';

/// Fake que conhece apenas o dominio (nenhum tipo Drift).
class _RepositorioFake implements VeiculoRepositorio {
  _RepositorioFake(this._respostas);

  final List<Object> _respostas; // List<Veiculo> ou Exception
  int leituras = 0;

  @override
  Future<String> cadastrar(CadastroVeiculo cadastro) async => 'novo';

  @override
  Future<void> atualizar(String id, CadastroVeiculo cadastro) async {}

  @override
  Future<void> definirPrincipal(String id) async {}

  @override
  Future<List<Veiculo>> listarInativos() async => <Veiculo>[];

  @override
  Future<void> inativar(String id) async {}

  @override
  Future<void> recuperar(String id) async {}

  @override
  Future<List<Veiculo>> listarAtivos() async {
    final resposta =
        _respostas[leituras < _respostas.length
            ? leituras
            : _respostas.length - 1];
    leituras++;
    if (resposta is Exception) throw resposta;
    return resposta as List<Veiculo>;
  }
}

const _veiculo = Veiculo(id: 'abc', ativo: true, principal: false);

void main() {
  test('inicia carregando e depois mostra o estado vazio', () async {
    final controlador = ControladorGaragem(_RepositorioFake([<Veiculo>[]]));
    expect(controlador.estado, isA<GaragemCarregando>());

    await Future<void>.delayed(Duration.zero);

    expect(controlador.estado, isA<GaragemVazia>());
  });

  test('mostra os dados quando ha veiculos', () async {
    final controlador = ControladorGaragem(
      _RepositorioFake([
        [_veiculo],
      ]),
    );
    await Future<void>.delayed(Duration.zero);

    final estado = controlador.estado;
    expect(estado, isA<GaragemComDados>());
    expect((estado as GaragemComDados).veiculos, [_veiculo]);
  });

  test('falha de leitura vira erro e nunca garagem vazia', () async {
    final controlador = ControladorGaragem(
      _RepositorioFake([Exception('falha')]),
    );
    await Future<void>.delayed(Duration.zero);

    expect(controlador.estado, isA<GaragemComErro>());
    expect(controlador.estado, isNot(isA<GaragemVazia>()));
  });

  test(
    'mensagem de erro e PT-BR e nao vaza caminho, SQL nem dado pessoal',
    () async {
      final controlador = ControladorGaragem(
        _RepositorioFake([
          Exception(
            r'SqliteException(14): Users\Example\AppData\meus_veiculos.sqlite, '
            'SELECT * FROM veiculos WHERE placa = ABC1D23',
          ),
        ]),
      );
      await Future<void>.delayed(Duration.zero);

      final mensagem = (controlador.estado as GaragemComErro).mensagem;
      expect(mensagem, mensagemErroLeituraGaragem);
      expect(mensagem, contains('Não foi possível'));
      for (final proibido in [
        r'C:\',
        'Users',
        '.sqlite',
        'SELECT',
        'Sqlite',
        'ABC1D23',
        'Maria',
      ]) {
        expect(mensagem, isNot(contains(proibido)));
      }
    },
  );

  test('tentar novamente rele o repositorio e se recupera do erro', () async {
    final repositorio = _RepositorioFake([
      Exception('falha'),
      [_veiculo],
    ]);
    final controlador = ControladorGaragem(repositorio);
    await Future<void>.delayed(Duration.zero);
    expect(controlador.estado, isA<GaragemComErro>());
    expect(repositorio.leituras, 1);

    await controlador.carregar();

    expect(repositorio.leituras, 2);
    expect(controlador.estado, isA<GaragemComDados>());
  });

  test('os quatro estados sao distintos', () {
    const estados = <EstadoGaragem>[
      GaragemCarregando(),
      GaragemVazia(),
      GaragemComDados([_veiculo]),
      GaragemComErro('x'),
    ];
    expect(estados.map((e) => e.runtimeType).toSet(), hasLength(4));
  });
}
