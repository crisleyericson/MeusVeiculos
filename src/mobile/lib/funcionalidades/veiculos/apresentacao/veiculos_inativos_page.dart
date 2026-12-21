import 'package:flutter/material.dart';

import '../dominio/veiculo.dart';
import '../dominio/veiculo_repositorio.dart';
import 'componentes_veiculo.dart';
import 'estado_garagem.dart';
import 'formatadores_veiculo.dart';

const chaveInativosCarregando = Key('inativos_carregando');
const chaveInativosVazios = Key('inativos_vazios');
const chaveInativosDados = Key('inativos_dados');
const chaveInativosErro = Key('inativos_erro');
const chaveInativosTentarNovamente = Key('inativos_tentar_novamente');

class VeiculosInativosPage extends StatefulWidget {
  const VeiculosInativosPage({required this.repositorio, super.key});
  final VeiculoRepositorio repositorio;

  @override
  State<VeiculosInativosPage> createState() => _VeiculosInativosPageState();
}

class _VeiculosInativosPageState extends State<VeiculosInativosPage> {
  late final ControladorInativos _controlador = ControladorInativos(
    widget.repositorio,
  );

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Veículos inativos')),
    body: ListenableBuilder(
      listenable: _controlador,
      builder: (context, _) => switch (_controlador.estado) {
        InativosCarregando() => const Center(
          key: chaveInativosCarregando,
          child: CircularProgressIndicator(),
        ),
        InativosVazios() => const Center(
          key: chaveInativosVazios,
          child: Text('Nenhum veículo inativo.'),
        ),
        InativosComErro(:final mensagem) => Center(
          key: chaveInativosErro,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(mensagem, textAlign: TextAlign.center),
              FilledButton(
                key: chaveInativosTentarNovamente,
                onPressed: _controlador.carregar,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
        InativosComDados(:final veiculos) => ListView(
          key: chaveInativosDados,
          children: [for (final veiculo in veiculos) _item(context, veiculo)],
        ),
      },
    ),
  );

  Widget _item(BuildContext context, Veiculo veiculo) => ListTile(
    leading: LogoMarca(veiculo.marca, tipo: veiculo.tipo, tamanho: 40),
    title: Text(veiculo.apelido ?? 'Veículo com cadastro incompleto'),
    subtitle: Text(
      '${veiculo.marca ?? 'Não informado'} / ${veiculo.modelo ?? 'Não informado'} · ${formatarOdometro(veiculo.odometroAtualKm)}',
    ),
    trailing: FilledButton(
      onPressed: () async {
        try {
          await widget.repositorio.recuperar(veiculo.id);
          if (!context.mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Veículo recuperado.')));
          Navigator.pop(context, true);
        } catch (_) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não foi possível recuperar o veículo.'),
            ),
          );
        }
      },
      child: const Text('Recuperar'),
    ),
  );
}
