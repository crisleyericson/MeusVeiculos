import 'package:flutter/widgets.dart';

import 'main.dart';
import 'nucleo/identidade/configuracao_ambiente.dart';
import 'nucleo/identidade/conta_servico.dart';
import 'nucleo/identidade/servico_sessao.dart';

void main() {
  const ambiente = ConfiguracaoAmbiente.staging;
  runApp(
    MeusVeiculosApp(
      criarSessao: () =>
          ServicoSessao(ambiente: ambiente, apiUrl: ambiente.apiUrl),
      criarContaServico: () => ContaServico(api: ambiente.apiUrl),
    ),
  );
}
