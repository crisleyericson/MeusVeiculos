import 'package:flutter/material.dart';

import 'estado_garagem.dart';
import 'cadastro_veiculo_page.dart';
import 'detalhes_veiculo_page.dart';
import 'formatadores_veiculo.dart';
import '../dominio/veiculo_repositorio.dart';
import '../dominio/veiculo_regras.dart';

/// Chaves estaveis para testes de integracao/widget.
const chaveGaragemPage = Key('garagem_page');
const chaveGaragemCarregando = Key('garagem_carregando');
const chaveGaragemVazia = Key('garagem_vazia');
const chaveGaragemDados = Key('garagem_dados');
const chaveGaragemErro = Key('garagem_erro');
const chaveGaragemTentarNovamente = Key('garagem_tentar_novamente');

/// Tela inicial do aplicativo: a Garagem. Nao depende de login nem rede.
class GaragemPage extends StatelessWidget {
  const GaragemPage({
    required this.controlador,
    required this.repositorio,
    super.key = chaveGaragemPage,
  });

  final ControladorGaragem controlador;
  final VeiculoRepositorio repositorio;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Minha garagem')),
      body: ListenableBuilder(
        listenable: controlador,
        builder: (context, _) => switch (controlador.estado) {
          GaragemCarregando() => const Center(
            key: chaveGaragemCarregando,
            child: CircularProgressIndicator(),
          ),
          GaragemVazia() => Center(
            key: chaveGaragemVazia,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Sua garagem está vazia'),
                  const SizedBox(height: 8),
                  const Text(
                    'Cadastre seu primeiro veículo para começar a gerenciar seus registros.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final salvo = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              CadastroVeiculoPage(repositorio: repositorio),
                        ),
                      );
                      if (salvo == true) await controlador.carregar();
                    },
                    child: const Text('Cadastrar veículo'),
                  ),
                ],
              ),
            ),
          ),
          GaragemComDados(:final veiculos) => ListView(
            key: chaveGaragemDados,
            children: [
              if (veiculos.any((v) => v.principal))
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(
                    'Principal',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              for (var i = 0; i < veiculos.length; i++)
                if (!veiculos.any((v) => v.principal) || veiculos[i].principal)
                  ListTile(
                    leading: const Icon(Icons.directions_car),
                    title: Text(
                      veiculos[i].apelido ?? 'Veículo com cadastro incompleto',
                    ),
                    subtitle: Text(
                      '${veiculos[i].marca ?? 'Não informado'} / ${veiculos[i].modelo ?? 'Não informado'}${veiculos[i].ano == null ? '' : ' · ${veiculos[i].ano}'} · ${formatarOdometro(veiculos[i].odometroInicialKm)}${veiculos[i].placaNormalizada == null ? '' : ' · ${VeiculoRegras.formatarPlaca(veiculos[i].placaNormalizada!)}'}',
                    ),
                    onTap: () async {
                      final atualizado = await Navigator.push<Object?>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DetalhesVeiculoPage(
                            veiculo: veiculos[i],
                            repositorio: repositorio,
                          ),
                        ),
                      );
                      if (atualizado is CadastroVeiculo) {
                        await controlador.carregar();
                      }
                    },
                  ),
              if (veiculos.any((v) => v.principal))
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(
                    'Outros veículos',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              for (var i = 0; i < veiculos.length; i++)
                if (veiculos.any((v) => v.principal) && !veiculos[i].principal)
                  ListTile(
                    leading: const Icon(Icons.directions_car),
                    title: Text(
                      veiculos[i].apelido ?? 'Veículo com cadastro incompleto',
                    ),
                    onTap: () async {
                      final atualizado = await Navigator.push<Object?>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DetalhesVeiculoPage(
                            veiculo: veiculos[i],
                            repositorio: repositorio,
                          ),
                        ),
                      );
                      if (atualizado is CadastroVeiculo) {
                        await controlador.carregar();
                      }
                    },
                  ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: () async {
                    final salvo = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CadastroVeiculoPage(repositorio: repositorio),
                      ),
                    );
                    if (salvo == true) await controlador.carregar();
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Cadastrar outro veículo'),
                ),
              ),
            ],
          ),
          GaragemComErro(:final mensagem) => Center(
            key: chaveGaragemErro,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(mensagem, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    key: chaveGaragemTentarNovamente,
                    onPressed: controlador.carregar,
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            ),
          ),
        },
      ),
    );
  }
}
