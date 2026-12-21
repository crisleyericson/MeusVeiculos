import 'package:flutter/widgets.dart';

import 'main.dart';
import 'nucleo/identidade/cliente_https_development.dart';
import 'nucleo/identidade/configuracao_ambiente.dart';
import 'nucleo/identidade/conta_servico.dart';
import 'nucleo/identidade/servico_sessao.dart';

void main() {
  const ambiente = ConfiguracaoAmbiente.desenvolvimento;
  runApp(
    MeusVeiculosApp(
      criarSessao: () => ServicoSessao(
        ambiente: ambiente,
        apiUrl: ambiente.apiUrl,
        clienteHttp: ClienteHttpsDevelopment(),
      ),
      criarContaServico: () =>
          ContaServico(cliente: ClienteHttpsDevelopment()),
      criarClientePerfil: ClienteHttpsDevelopment.new,
    ),
  );
}
