import 'package:flutter/material.dart';

import '../dominio/veiculo.dart';
import '../dominio/veiculo_regras.dart';
import 'formatadores_veiculo.dart';

class DetalhesVeiculoPage extends StatelessWidget {
  const DetalhesVeiculoPage({required this.veiculo, super.key});

  final Veiculo veiculo;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(veiculo.apelido ?? 'Detalhes do veículo')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _campo('Apelido', veiculo.apelido),
            _campo('Marca', veiculo.marca),
            _campo('Modelo', veiculo.modelo),
            _campo('Ano', veiculo.ano?.toString()),
            _campo('Odômetro inicial', formatarOdometro(veiculo.odometroInicialKm)),
            _campo(
              'Placa',
              veiculo.placaNormalizada == null
                  ? null
                  : VeiculoRegras.formatarPlaca(veiculo.placaNormalizada!),
            ),
          ],
        ),
      );

  Widget _campo(String rotulo, String? valor) => ListTile(
        title: Text(rotulo),
        subtitle: Text(valor?.isNotEmpty == true ? valor! : 'Não informado'),
      );
}
