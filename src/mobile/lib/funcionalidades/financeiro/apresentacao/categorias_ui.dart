import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/capitalizacao.dart';
import '../../../nucleo/visual/tema.dart';
import '../../veiculos/apresentacao/componentes_veiculo.dart';
import '../../veiculos/dominio/registros.dart';
import '../dominio/categorias.dart';
import '../dominio/repositorio.dart';

/// Ações em texto: o azul primário tem só 3,2:1 sobre o fundo de diálogos;
/// o azul claro passa de 7:1 (WCAG 1.4.3).
final acaoTexto = TextButton.styleFrom(foregroundColor: Visual.azulClaro);

/// Vermelho de erro legível (≥ 4,5:1) sobre o fundo de diálogos.
const erroLegivel = Color(0xFFFCA5A5);

/// Pede o nome de uma categoria e a cria. Devolve a categoria criada ou nulo
/// se a pessoa cancelou.
Future<CategoriaPersonalizada?> mostrarNovaCategoria(
  BuildContext context, {
  required FinanceiroRepositorio repositorio,
  required TipoLancamento tipo,
  required List<CategoriaPersonalizada> existentes,
}) => showDialog<CategoriaPersonalizada>(
  context: context,
  builder: (_) => _DialogoNomeCategoria(
    titulo:
        'Nova categoria de ${tipo == TipoLancamento.despesa ? 'despesa' : 'receita'}',
    tipo: tipo,
    existentes: existentes,
    confirmar: (nome) => repositorio.criarCategoria(tipo, nome),
  ),
);

Future<CategoriaPersonalizada?> _renomear(
  BuildContext context, {
  required FinanceiroRepositorio repositorio,
  required CategoriaPersonalizada categoria,
  required List<CategoriaPersonalizada> existentes,
}) => showDialog<CategoriaPersonalizada>(
  context: context,
  builder: (_) => _DialogoNomeCategoria(
    titulo: 'Renomear categoria',
    tipo: categoria.tipo,
    existentes: existentes,
    nomeInicial: categoria.nome,
    ignorarId: categoria.id,
    confirmar: (nome) => repositorio.renomearCategoria(categoria.id, nome),
  ),
);

class _DialogoNomeCategoria extends StatefulWidget {
  const _DialogoNomeCategoria({
    required this.titulo,
    required this.tipo,
    required this.existentes,
    required this.confirmar,
    this.nomeInicial,
    this.ignorarId,
  });

  final String titulo;
  final TipoLancamento tipo;
  final List<CategoriaPersonalizada> existentes;
  final String? nomeInicial;
  final String? ignorarId;
  final Future<CategoriaPersonalizada> Function(String nome) confirmar;

  @override
  State<_DialogoNomeCategoria> createState() => _DialogoNomeCategoriaState();
}

class _DialogoNomeCategoriaState extends State<_DialogoNomeCategoria> {
  late final _nome = TextEditingController(text: widget.nomeInicial);
  String? _erro;
  bool _salvando = false;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    final erro = validarNomeCategoria(
      _nome.text,
      widget.tipo,
      widget.existentes,
      ignorarId: widget.ignorarId,
    );
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final criada = await widget.confirmar(nomeCategoriaGravado(_nome.text));
      if (mounted) Navigator.pop(context, criada);
    } on RegistroInvalido catch (e) {
      if (mounted) {
        setState(() {
          _erro = e.mensagem;
          _salvando = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro = 'Não foi possível salvar a categoria.';
          _salvando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.titulo),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CampoTexto(
          key: const Key('campo_nome_categoria'),
          controller: _nome,
          rotulo: 'Nome *',
          maxLength: nomeCategoriaMaximo,
          aoMudar: (_) {
            if (_erro != null) setState(() => _erro = null);
          },
        ),
        if (_erro != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _erro!,
              key: const Key('erro_nome_categoria'),
              style: const TextStyle(color: erroLegivel),
            ),
          ),
        const SizedBox(height: 8),
        const Text(
          'Vale para todos os veículos da conta. Pode ser renomeada ou '
          'arquivada depois, sem perder o histórico.',
          style: TextStyle(color: Visual.secundario, fontSize: 12),
        ),
      ],
    ),
    actions: [
      TextButton(
        style: acaoTexto,
        onPressed: _salvando ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        key: const Key('confirmar_categoria'),
        onPressed: _salvando ? null : _confirmar,
        child: const Text('Salvar'),
      ),
    ],
  );
}

/// Categorias personalizadas: criar, renomear, arquivar e reativar. As
/// iniciais aparecem sem ações. Nada é excluído (decisão F1).
class GerenciarCategoriasPage extends StatefulWidget {
  const GerenciarCategoriasPage({
    required this.repositorio,
    this.tipoInicial = TipoLancamento.despesa,
    super.key,
  });

  final FinanceiroRepositorio repositorio;
  final TipoLancamento tipoInicial;

  @override
  State<GerenciarCategoriasPage> createState() =>
      _GerenciarCategoriasPageState();
}

class _GerenciarCategoriasPageState extends State<GerenciarCategoriasPage> {
  late TipoLancamento _tipo = widget.tipoInicial;
  List<CategoriaPersonalizada>? _todas;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final todas = await widget.repositorio.listarCategorias();
      if (mounted) {
        setState(() {
          _todas = todas;
          _erro = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível carregar as categorias.');
      }
    }
  }

  Future<void> _executar(Future<void> Function() acao) async {
    try {
      await acao();
    } on RegistroInvalido catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.mensagem)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível concluir.')),
        );
      }
    }
    if (mounted) await _carregar();
  }

  @override
  Widget build(BuildContext context) {
    final todas = _todas;
    final doTipo = [
      for (final c in todas ?? const <CategoriaPersonalizada>[])
        if (c.tipo == _tipo) c,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Categorias')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: FilledButton.icon(
            key: const Key('nova_categoria'),
            onPressed: todas == null
                ? null
                : () async {
                    final c = await mostrarNovaCategoria(
                      context,
                      repositorio: widget.repositorio,
                      tipo: _tipo,
                      existentes: todas,
                    );
                    if (c != null && mounted) await _carregar();
                  },
            icon: const Icon(Icons.add),
            label: const Text('Nova categoria'),
          ),
        ),
      ),
      body: _erro != null
          ? Center(child: Text(_erro!))
          : todas == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(Visual.margem),
              children: [
                SegmentedButton<TipoLancamento>(
                  key: const Key('tipo_categorias'),
                  segments: const [
                    ButtonSegment(
                      value: TipoLancamento.despesa,
                      label: Text('Despesas'),
                    ),
                    ButtonSegment(
                      value: TipoLancamento.receita,
                      label: Text('Receitas'),
                    ),
                  ],
                  selected: {_tipo},
                  onSelectionChanged: (s) => setState(() => _tipo = s.single),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Personalizadas',
                  style: TextStyle(color: Visual.secundario),
                ),
                const SizedBox(height: 8),
                if (doTipo.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Nenhuma categoria personalizada. Crie uma para '
                      'classificar lançamentos que não cabem nas iniciais.',
                      key: Key('categorias_vazio'),
                    ),
                  ),
                for (final c in doTipo)
                  Cartao(
                    key: Key('categoria_${c.id}'),
                    filhos: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.nome,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (c.arquivada)
                            const Text(
                              'Arquivada',
                              style: TextStyle(color: Visual.secundario),
                            ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            style: acaoTexto,
                            key: Key('renomear_${c.id}'),
                            onPressed: () async {
                              final r = await _renomear(
                                context,
                                repositorio: widget.repositorio,
                                categoria: c,
                                existentes: todas,
                              );
                              if (r != null && mounted) await _carregar();
                            },
                            child: const Text('Renomear'),
                          ),
                          if (c.arquivada)
                            TextButton(
                              style: acaoTexto,
                              key: Key('reativar_${c.id}'),
                              onPressed: () => _executar(
                                () =>
                                    widget.repositorio.reativarCategoria(c.id),
                              ),
                              child: const Text('Reativar'),
                            )
                          else
                            TextButton(
                              style: acaoTexto,
                              key: Key('arquivar_${c.id}'),
                              onPressed: () => _executar(
                                () =>
                                    widget.repositorio.arquivarCategoria(c.id),
                              ),
                              child: const Text('Arquivar'),
                            ),
                        ],
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                const Text(
                  'Iniciais (não editáveis)',
                  style: TextStyle(color: Visual.secundario),
                ),
                const SizedBox(height: 8),
                Text(
                  categoriasIniciais(_tipo).map((c) => c.rotulo).join(', '),
                  key: const Key('categorias_iniciais'),
                ),
              ],
            ),
    );
  }
}
