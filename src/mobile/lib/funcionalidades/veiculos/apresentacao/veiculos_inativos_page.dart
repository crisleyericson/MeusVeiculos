import 'package:flutter/material.dart';

import '../dominio/veiculo.dart';
import '../dominio/veiculo_repositorio.dart';
import 'formatadores_veiculo.dart';

class VeiculosInativosPage extends StatefulWidget {
  const VeiculosInativosPage({required this.repositorio, super.key});
  final VeiculoRepositorio repositorio;

  @override
  State<VeiculosInativosPage> createState() => _VeiculosInativosPageState();
}

class _VeiculosInativosPageState extends State<VeiculosInativosPage> {
  late Future<List<Veiculo>> _consulta = widget.repositorio.listarInativos();

  void _tentarNovamente() => setState(() {
    _consulta = widget.repositorio.listarInativos();
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Veículos inativos')),
    body: FutureBuilder<List<Veiculo>>(
      future: _consulta,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Não foi possível consultar os veículos inativos.'),
                FilledButton(
                  onPressed: _tentarNovamente,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          );
        }
        final veiculos = snapshot.data!;
        if (veiculos.isEmpty) {
          return const Center(child: Text('Nenhum veículo inativo.'));
        }
        return ListView(
          children: [
            for (final veiculo in veiculos)
              ListTile(
                title: Text(
                  veiculo.apelido ?? 'Veículo com cadastro incompleto',
                ),
                subtitle: Text(
                  '${veiculo.marca ?? 'Não informado'} / ${veiculo.modelo ?? 'Não informado'} · ${formatarOdometro(veiculo.odometroInicialKm)}',
                ),
                trailing: FilledButton(
                  onPressed: () async {
                    try {
                      await widget.repositorio.recuperar(veiculo.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Veículo recuperado.')),
                        );
                        Navigator.pop(context, true);
                      }
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Não foi possível recuperar o veículo.',
                            ),
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Recuperar'),
                ),
              ),
          ],
        );
      },
    ),
  );
}
