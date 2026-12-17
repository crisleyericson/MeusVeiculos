import 'package:flutter/foundation.dart';

import '../dominio/veiculo.dart';
import '../dominio/veiculo_repositorio.dart';

/// Mensagem exibida quando a leitura local falha (T-01-03: generica, sem
/// caminho de arquivo, SQL ou dado pessoal).
const mensagemErroLeituraGaragem =
    'Não foi possível carregar sua garagem. Tente novamente.';

/// Estados observaveis da Garagem (D-03): carregando, vazio, dados e erro.
sealed class EstadoGaragem {
  const EstadoGaragem();
}

class GaragemCarregando extends EstadoGaragem {
  const GaragemCarregando();
}

class GaragemVazia extends EstadoGaragem {
  const GaragemVazia();
}

class GaragemComDados extends EstadoGaragem {
  const GaragemComDados(this.veiculos);

  final List<Veiculo> veiculos;
}

class GaragemComErro extends EstadoGaragem {
  const GaragemComErro(this.mensagem);

  final String mensagem;
}

sealed class EstadoInativos {
  const EstadoInativos();
}

class InativosCarregando extends EstadoInativos {
  const InativosCarregando();
}

class InativosVazios extends EstadoInativos {
  const InativosVazios();
}

class InativosComDados extends EstadoInativos {
  const InativosComDados(this.veiculos);

  final List<Veiculo> veiculos;
}

class InativosComErro extends EstadoInativos {
  const InativosComErro(this.mensagem);

  final String mensagem;
}

const mensagemErroLeituraInativos =
    'Não foi possível consultar os veículos inativos. Tente novamente.';

class ControladorInativos extends ChangeNotifier {
  ControladorInativos(this._repositorio) {
    carregar();
  }

  final VeiculoRepositorio _repositorio;
  EstadoInativos _estado = const InativosCarregando();
  bool _descartado = false;

  EstadoInativos get estado => _estado;

  Future<void> carregar() async {
    _definir(const InativosCarregando());
    try {
      final veiculos = await _repositorio.listarInativos();
      _definir(
        veiculos.isEmpty ? const InativosVazios() : InativosComDados(veiculos),
      );
    } catch (_) {
      _definir(const InativosComErro(mensagemErroLeituraInativos));
    }
  }

  void _definir(EstadoInativos novo) {
    if (_descartado) return;
    _estado = novo;
    notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}

/// Estado simples por tela da Garagem: carrega ao criar e permite repetir
/// a leitura. Falha de leitura nunca vira garagem vazia (D-05).
class ControladorGaragem extends ChangeNotifier {
  ControladorGaragem(this._repositorio) {
    carregar();
  }

  final VeiculoRepositorio _repositorio;
  EstadoGaragem _estado = const GaragemCarregando();
  bool _descartado = false;

  EstadoGaragem get estado => _estado;

  Future<void> carregar() async {
    _definir(const GaragemCarregando());
    try {
      final veiculos = await _repositorio.listarAtivos();
      _definir(
        veiculos.isEmpty ? const GaragemVazia() : GaragemComDados(veiculos),
      );
    } catch (_) {
      // Detalhes da excecao (SQL, caminho, dados) nao sao exibidos nem
      // registrados.
      _definir(const GaragemComErro(mensagemErroLeituraGaragem));
    }
  }

  void _definir(EstadoGaragem novo) {
    if (_descartado) return;
    _estado = novo;
    notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
