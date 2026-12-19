import 'package:flutter/widgets.dart';

import 'main.dart';
import 'nucleo/identidade/cliente_https_development.dart';
import 'nucleo/identidade/conta_servico.dart';

void main() => runApp(
  MeusVeiculosApp(
    criarContaServico: () => ContaServico(cliente: ClienteHttpsDevelopment()),
  ),
);
