import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/capitalizacao.dart';

import '../../../nucleo/visual/tema.dart';
import '../dominio/marcas.dart';
import '../dominio/registros.dart';
import 'componentes_veiculo.dart';

/// Seletor pesquisável de fabricantes. Devolve o nome escolhido ou digitado.
class SeletorMarcasPage extends StatefulWidget {
  const SeletorMarcasPage({this.tipo, this.atual = '', super.key});

  final TipoVeiculo? tipo;
  final String atual;

  @override
  State<SeletorMarcasPage> createState() => _SeletorMarcasPageState();
}

class _SeletorMarcasPageState extends State<SeletorMarcasPage> {
  String _busca = '';

  Future<void> _outraMarca() async {
    final nome = await showDialog<String>(
      context: context,
      builder: (_) => _OutraMarca(
        inicial: buscarMarca(widget.atual) == null ? widget.atual : '',
      ),
    );
    if (nome != null && mounted) Navigator.pop(context, nome);
  }

  @override
  Widget build(BuildContext context) {
    final lista = filtrarMarcas(widget.tipo, _busca);
    final selecionada = buscarMarca(widget.atual);
    return Scaffold(
      appBar: AppBar(title: const Text('Selecionar marca')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Buscar marca',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _busca = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: lista.length + 1,
              itemBuilder: (context, i) {
                if (i == lista.length) {
                  return ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: const Text('Outra marca'),
                    subtitle: const Text('Digitar o nome'),
                    onTap: _outraMarca,
                  );
                }
                final marca = lista[i];
                return ListTile(
                  leading: LogoMarca(
                    marca.nome,
                    tipo: widget.tipo,
                    tamanho: 44,
                  ),
                  title: Text(marca.nome),
                  trailing: marca == selecionada
                      ? const Icon(Icons.check, color: Visual.azulClaro)
                      : null,
                  onTap: () => Navigator.pop(context, marca.nome),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OutraMarca extends StatefulWidget {
  const _OutraMarca({required this.inicial});
  final String inicial;

  @override
  State<_OutraMarca> createState() => _OutraMarcaState();
}

class _OutraMarcaState extends State<_OutraMarca> {
  late final _nome = TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  void _usar() {
    final nome = _nome.text.trim();
    if (nome.isNotEmpty) Navigator.pop(context, nome);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Outra marca'),
    content: TextField(
      controller: _nome,
      textCapitalization: TextCapitalization.sentences,
      inputFormatters: const [CapitalizarInicio()],
      autofocus: true,
      decoration: const InputDecoration(labelText: 'Nome da marca'),
      onSubmitted: (_) => _usar(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      TextButton(onPressed: _usar, child: const Text('Usar')),
    ],
  );
}
