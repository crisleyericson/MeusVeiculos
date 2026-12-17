import 'package:flutter/material.dart';

import '../dominio/veiculo.dart';
import '../dominio/veiculo_regras.dart';
import 'formatadores_veiculo.dart';
import 'cadastro_veiculo_page.dart';
import '../dominio/veiculo_repositorio.dart';

class DetalhesVeiculoPage extends StatefulWidget {
  const DetalhesVeiculoPage({
    required this.veiculo,
    this.repositorio,
    super.key,
  });

  final Veiculo veiculo;
  final VeiculoRepositorio? repositorio;

  @override
  State<DetalhesVeiculoPage> createState() => _DetalhesVeiculoPageState();
}

class _DetalhesVeiculoPageState extends State<DetalhesVeiculoPage> {
  late Veiculo _veiculo = widget.veiculo;
  // D-20: após salvar a edição permanece-se nos detalhes; a garagem só
  // precisa recarregar quando o usuário voltar.
  bool _alterado = false;
  // WR-05: enquanto definirPrincipal escreve, o voltar é ignorado e a estrela
  // fica desabilitada, para a recarga da garagem não se perder.
  bool _processando = false;

  Future<void> _editar() async {
    final atualizado = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => CadastroVeiculoPage(
          repositorio: widget.repositorio!,
          veiculo: _veiculo,
        ),
      ),
    );
    if (atualizado is! CadastroVeiculo || !mounted) return;
    setState(() {
      _alterado = true;
      _veiculo = Veiculo(
        id: _veiculo.id,
        ativo: _veiculo.ativo,
        principal: _veiculo.principal,
        apelido: atualizado.apelido,
        marca: atualizado.marca,
        modelo: atualizado.modelo,
        ano: atualizado.ano,
        odometroInicialKm: atualizado.odometroInicialKm,
        placaNormalizada: atualizado.placaNormalizada,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final repositorio = widget.repositorio;
    final veiculo = _veiculo;
    return PopScope<Object?>(
      canPop: !_alterado && !_processando,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_processando) Navigator.pop(context, true);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(veiculo.apelido ?? 'Detalhes do veículo'),
          actions: [
            if (repositorio != null && veiculo.ativo && !veiculo.principal)
              IconButton(
                icon: const Icon(Icons.star_border),
                tooltip: 'Definir como principal',
                onPressed: _processando
                    ? null
                    : () async {
                        try {
                          final possuiPrincipal =
                              (await repositorio.listarAtivos()).any(
                                (outro) =>
                                    outro.principal && outro.id != veiculo.id,
                              );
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
                                  onPressed: () =>
                                      Navigator.pop(context, false),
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
                            setState(() => _processando = true);
                            await repositorio.definirPrincipal(veiculo.id);
                            if (!context.mounted) return;
                            // WR-07: reconcile by id only while the form owns the top route.
                            if (ModalRoute.of(context)?.isCurrent == false) {
                              final persistido =
                                  (await repositorio.listarAtivos())
                                      .where((item) => item.id == veiculo.id)
                                      .firstOrNull;
                              if (!context.mounted) return;
                              if (persistido == null) {
                                throw StateError('veículo não encontrado');
                              }
                              setState(() {
                                _veiculo = persistido;
                                _processando = false;
                                _alterado = true;
                              });
                            } else {
                              Navigator.pop(context, true);
                            }
                          }
                        } catch (_) {
                          if (!context.mounted) return;
                          setState(() => _processando = false);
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
            if (repositorio != null && veiculo.ativo)
              IconButton(
                icon: const Icon(Icons.archive_outlined),
                tooltip: 'Inativar veículo',
                onPressed: _processando
                    ? null
                    : () async {
                        final confirmar = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Inativar veículo?'),
                            content: const Text(
                              'O veículo sairá da garagem ativa, mas seus dados serão preservados e poderão ser recuperados.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancelar'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Inativar'),
                              ),
                            ],
                          ),
                        );
                        if (confirmar != true || !context.mounted) return;
                        setState(() => _processando = true);
                        try {
                          await repositorio.inativar(veiculo.id);
                          if (context.mounted) Navigator.pop(context, true);
                        } catch (_) {
                          if (!context.mounted) return;
                          setState(() => _processando = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Não foi possível inativar o veículo.',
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
                onPressed: _editar,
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
            _campo(
              'Odômetro inicial',
              formatarOdometro(veiculo.odometroInicialKm),
            ),
            _campo(
              'Placa',
              veiculo.placaNormalizada == null
                  ? null
                  : VeiculoRegras.formatarPlaca(veiculo.placaNormalizada!),
            ),
          ],
        ),
      ),
    );
  }

  Widget _campo(String rotulo, String? valor) => ListTile(
    title: Text(rotulo),
    subtitle: Text(valor?.isNotEmpty == true ? valor! : 'Não informado'),
  );
}
