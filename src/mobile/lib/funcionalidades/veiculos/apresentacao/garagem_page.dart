import 'package:flutter/material.dart';

import 'estado_garagem.dart';
import 'cadastro_veiculo_page.dart';
import 'detalhes_veiculo_page.dart';
import 'veiculos_inativos_page.dart';
import 'formatadores_veiculo.dart';
import '../dominio/veiculo.dart';
import '../dominio/veiculo_repositorio.dart';
import '../dominio/veiculo_regras.dart';
import '../../../nucleo/visual/tema.dart';

/// Chaves estaveis para testes de integracao/widget.
const chaveGaragemPage = Key('garagem_page');
const chaveGaragemCarregando = Key('garagem_carregando');
const chaveGaragemVazia = Key('garagem_vazia');
const chaveGaragemDados = Key('garagem_dados');
const chaveGaragemErro = Key('garagem_erro');
const chaveGaragemTentarNovamente = Key('garagem_tentar_novamente');

/// A Garagem, local ou de uma conta. Nao depende de rede.
class GaragemPage extends StatelessWidget {
  const GaragemPage({
    required this.controlador,
    required this.repositorio,
    this.aoAbrirPerfil,
    this.aoAbrirConta,
    this.aoAbrirBackup,
    this.avisos = const [],
    super.key = chaveGaragemPage,
  });

  final ControladorGaragem controlador;
  final VeiculoRepositorio repositorio;
  final VoidCallback? aoAbrirPerfil;
  final VoidCallback? aoAbrirConta;
  final VoidCallback? aoAbrirBackup;
  final List<Widget> avisos;

  Future<void> _abrirDetalhes(BuildContext context, Veiculo veiculo) async {
    final atualizado = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DetalhesVeiculoPage(veiculo: veiculo, repositorio: repositorio),
      ),
    );
    if (atualizado != null) await controlador.carregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Minha garagem'),
        actions: [
          if (aoAbrirPerfil != null)
            IconButton(
              tooltip: 'Meu perfil',
              icon: const Icon(Icons.account_circle_outlined),
              onPressed: aoAbrirPerfil,
            ),
          if (aoAbrirConta != null)
            IconButton(
              tooltip: 'Conta',
              icon: const Icon(Icons.login),
              onPressed: aoAbrirConta,
            ),
          if (aoAbrirBackup != null)
            IconButton(
              tooltip: 'Backup',
              icon: const Icon(Icons.save_alt),
              onPressed: aoAbrirBackup,
            ),
          IconButton(
            tooltip: 'Ver inativos',
            icon: const Icon(Icons.inventory_2_outlined),
            onPressed: () async {
              final recuperado = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      VeiculosInativosPage(repositorio: repositorio),
                ),
              );
              if (recuperado == true) await controlador.carregar();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          ...avisos,
          Expanded(
            child: ListenableBuilder(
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
                                builder: (_) => CadastroVeiculoPage(
                                  repositorio: repositorio,
                                ),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        '${veiculos.length} ${veiculos.length == 1 ? 'veículo' : 'veículos'}',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                    for (final veiculo in veiculos)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Material(
                          color: Visual.superficie,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _abrirDetalhes(context, veiculo),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  const SizedBox(
                                    width: 72,
                                    child: Icon(
                                      Icons.directions_car_outlined,
                                      size: 48,
                                      color: Visual.azulClaro,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          veiculo.apelido ??
                                              'Veículo com cadastro incompleto',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          '${veiculo.marca ?? 'Não informado'} / ${veiculo.modelo ?? 'Não informado'}${veiculo.ano == null ? '' : ' · ${veiculo.ano}'}',
                                        ),
                                        Text(
                                          '${formatarOdometro(veiculo.odometroInicialKm)}${veiculo.placaNormalizada == null ? '' : ' · ${VeiculoRegras.formatarPlaca(veiculo.placaNormalizada!)}'}',
                                        ),
                                        if (veiculo.principal)
                                          const Text(
                                            'Principal',
                                            style: TextStyle(
                                              color: Visual.azulClaro,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right),
                                ],
                              ),
                            ),
                          ),
                        ),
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
          ),
        ],
      ),
    );
  }
}
