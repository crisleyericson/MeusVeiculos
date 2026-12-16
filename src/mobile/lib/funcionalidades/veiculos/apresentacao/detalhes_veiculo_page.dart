import 'package:flutter/material.dart';

import '../dominio/veiculo.dart';
import '../dominio/veiculo_regras.dart';
import 'formatadores_veiculo.dart';
import 'cadastro_veiculo_page.dart';
import '../dominio/veiculo_repositorio.dart';

class DetalhesVeiculoPage extends StatelessWidget {
  const DetalhesVeiculoPage({
    required this.veiculo,
    this.repositorio,
    super.key,
  });

  final Veiculo veiculo;
  final VeiculoRepositorio? repositorio;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(veiculo.apelido ?? 'Detalhes do veículo'),
      actions: [
        if (repositorio != null && veiculo.ativo && !veiculo.principal)
          IconButton(
            icon: const Icon(Icons.star_border),
            tooltip: 'Definir como principal',
            onPressed: () async {
              try {
                final possuiPrincipal = (await repositorio!
                        .listarAtivos())
                    .any((outro) => outro.principal && outro.id != veiculo.id);
                if (!context.mounted) return;
                final confirmar = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(
                      possuiPrincipal
                          ? 'Substituir veículo principal?'
                          : 'Definir este veículo como principal?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancelar'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Definir como principal'),
                      ),
                    ],
                  ),
                );
                if (confirmar == true) {
                  await repositorio!.definirPrincipal(veiculo.id);
                  if (!context.mounted) return;
                  Navigator.pop(context, true);
                }
              } catch (_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Não foi possível definir o veículo como principal.',
                    ),
                  ),
                );
              }
            },
          ),
        if (repositorio != null)
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Editar',
            onPressed: () async {
              final atualizado = await Navigator.push<Object?>(
                context,
                MaterialPageRoute(
                  builder: (_) => CadastroVeiculoPage(
                    repositorio: repositorio!,
                    veiculo: veiculo,
                  ),
                ),
              );
              if (atualizado is CadastroVeiculo && context.mounted) {
                Navigator.pop(context, atualizado);
              }
            },
          ),
      ],
    ),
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
