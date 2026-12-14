import 'package:flutter/material.dart';

import 'estado_garagem.dart';

/// Chaves estaveis para testes de integracao/widget.
const chaveGaragemPage = Key('garagem_page');
const chaveGaragemCarregando = Key('garagem_carregando');
const chaveGaragemVazia = Key('garagem_vazia');
const chaveGaragemDados = Key('garagem_dados');
const chaveGaragemErro = Key('garagem_erro');
const chaveGaragemTentarNovamente = Key('garagem_tentar_novamente');

/// Tela inicial do aplicativo: a Garagem. Nao depende de login nem rede.
class GaragemPage extends StatelessWidget {
  const GaragemPage({required this.controlador, super.key = chaveGaragemPage});

  final ControladorGaragem controlador;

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
          GaragemVazia() => const Center(
              key: chaveGaragemVazia,
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Sua garagem está vazia. Em breve você poderá cadastrar seu primeiro veículo.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          GaragemComDados(:final veiculos) => ListView.builder(
              key: chaveGaragemDados,
              itemCount: veiculos.length,
              itemBuilder: (context, i) => ListTile(
                leading: const Icon(Icons.directions_car),
                title: Text('Veículo ${i + 1}'),
                subtitle: veiculos[i].principal ? const Text('Principal') : null,
              ),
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
