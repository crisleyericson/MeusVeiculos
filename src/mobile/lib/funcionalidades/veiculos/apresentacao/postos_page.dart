import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/capitalizacao.dart';

import '../../../nucleo/visual/tema.dart';
import '../dados/registros_locais.dart';
import '../dominio/registros.dart';
import 'componentes_veiculo.dart';

/// Resultado do seletor: [posto] nulo significa "sem posto".
class PostoEscolhido {
  const PostoEscolhido(this.posto);
  final Posto? posto;
}

/// Seleção, cadastro, edição e remoção de postos (ABA-04).
class PostosPage extends StatefulWidget {
  const PostosPage({required this.registros, this.selecionado, super.key});

  final RegistrosLocais registros;
  final String? selecionado;

  @override
  State<PostosPage> createState() => _PostosPageState();
}

class _PostosPageState extends State<PostosPage> {
  final _nome = TextEditingController();
  final _bandeira = TextEditingController();
  final _cidade = TextEditingController();
  List<Posto> _postos = const [];
  Posto? _editando;
  String _busca = '';
  String? _erro;
  Posto? _repetido;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _nome.dispose();
    _bandeira.dispose();
    _cidade.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final postos = await widget.registros.listarPostos();
      if (mounted) setState(() => _postos = postos);
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível carregar os postos.');
      }
    }
  }

  void _escolher(Posto? posto) => Navigator.pop(context, PostoEscolhido(posto));

  void _preencher(Posto? posto) => setState(() {
    _editando = posto;
    _nome.text = posto?.nome ?? '';
    _bandeira.text = posto?.bandeira ?? '';
    _cidade.text = posto?.cidade ?? '';
    _erro = null;
    _repetido = null;
  });

  Future<void> _salvar() async {
    setState(() {
      _erro = null;
      _repetido = null;
    });
    try {
      final novo = _editando == null;
      final id = await widget.registros.salvarPosto(
        id: _editando?.id,
        nome: _nome.text,
        bandeira: _bandeira.text,
        cidade: _cidade.text,
      );
      if (!mounted) return;
      _preencher(null);
      await _carregar();
      if (novo && mounted) {
        _escolher(_postos.firstWhere((p) => p.id == id));
      }
    } on PostoDuplicado catch (e) {
      setState(() {
        _erro = 'Já existe o posto "${e.existente.nome}".';
        _repetido = e.existente;
      });
    } on RegistroInvalido catch (e) {
      setState(() => _erro = e.mensagem);
    } catch (_) {
      setState(() => _erro = 'Não foi possível salvar o posto.');
    }
  }

  Future<void> _remover(Posto posto) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remover ${posto.nome}?'),
        content: const Text(
          'Abastecimentos já registrados continuam mostrando este posto.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    try {
      await widget.registros.removerPosto(posto.id);
      if (_editando?.id == posto.id) _preencher(null);
      await _carregar();
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível remover o posto.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final busca = _busca.trim().toLowerCase();
    return Scaffold(
      appBar: AppBar(title: const Text('Selecionar posto')),
      body: ListView(
        padding: const EdgeInsets.all(Visual.margem),
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Buscar',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _busca = v),
          ),
          const SizedBox(height: 12),
          for (final posto in _postos)
            if (posto.nome.toLowerCase().contains(busca))
              Cartao(
                aoTocar: () => _escolher(posto),
                filhos: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              posto.nome,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (posto.bandeira != null || posto.cidade != null)
                              Text(
                                [?posto.bandeira, ?posto.cidade].join(' · '),
                                style: const TextStyle(
                                  color: Visual.secundario,
                                  fontSize: 13,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (posto.id == widget.selecionado)
                        const Icon(Icons.check, color: Visual.azulClaro),
                      PopupMenuButton<bool>(
                        tooltip: 'Opções de ${posto.nome}',
                        onSelected: (editar) =>
                            editar ? _preencher(posto) : _remover(posto),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: true, child: Text('Editar')),
                          PopupMenuItem(value: false, child: Text('Remover')),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
          Cartao(
            aoTocar: () => _escolher(null),
            filhos: const [
              Text('Sem posto', style: TextStyle(fontWeight: FontWeight.w700)),
              Text(
                'Deixar em branco',
                style: TextStyle(color: Visual.secundario, fontSize: 13),
              ),
            ],
          ),
          const Divider(),
          Text(
            _editando == null ? 'Novo posto' : 'Editar posto',
            style: const TextStyle(color: Visual.secundario),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('campo_posto_nome'),
            controller: _nome,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: const [CapitalizarInicio()],
            decoration: const InputDecoration(labelText: 'Nome *'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bandeira,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: const [CapitalizarInicio()],
            decoration: const InputDecoration(labelText: 'Bandeira'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cidade,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: const [CapitalizarInicio()],
            decoration: const InputDecoration(labelText: 'Cidade'),
          ),
          if (_erro != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _erro!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (_repetido != null)
            TextButton(
              onPressed: () => _escolher(_repetido),
              child: Text('Usar "${_repetido!.nome}"'),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _salvar,
            child: Text(
              _editando == null ? 'Cadastrar e selecionar' : 'Salvar posto',
            ),
          ),
          if (_editando != null)
            TextButton(
              onPressed: () => _preencher(null),
              child: const Text('Cancelar edição'),
            ),
        ],
      ),
    );
  }
}
