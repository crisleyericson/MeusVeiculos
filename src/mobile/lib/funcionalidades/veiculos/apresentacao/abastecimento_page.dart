import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/capitalizacao.dart';

import '../../../nucleo/visual/tema.dart';
import '../dados/registros_locais.dart';
import '../dominio/calculo_abastecimento.dart';
import '../dominio/registros.dart';
import '../dominio/veiculo.dart';
import '../dominio/veiculo_repositorio.dart';
import 'cadastro_veiculo_page.dart';
import 'componentes_veiculo.dart';
import 'formatadores_veiculo.dart';
import 'campo_numero.dart';
import 'odometro_page.dart'
    show AcaoConflito, mensagemOdometro, mostrarConflitoOdometro;
import 'postos_page.dart';

/// Um veículo sem tipo ou combustíveis pede os dois antes (D5). Devolve o
/// veículo completo, ou nulo se a pessoa desistiu.
Future<Veiculo?> _completarVeiculo(
  BuildContext context,
  VeiculoRepositorio repositorio,
  Veiculo veiculo,
) async {
  if (veiculo.tipo != null && veiculo.combustiveis.isNotEmpty) return veiculo;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Antes de abastecer, informe o tipo e os combustíveis.'),
    ),
  );
  final salvo = await Navigator.push<Object?>(
    context,
    MaterialPageRoute(
      builder: (_) => CadastroVeiculoPage(
        repositorio: repositorio,
        veiculo: veiculo,
        exigirCombustiveis: true,
      ),
    ),
  );
  if (salvo == null) return null;
  return (await repositorio.listarAtivos()).firstWhere(
    (v) => v.id == veiculo.id,
  );
}

/// Abre o registro ou a edição de um abastecimento.
Future<void> abrirAbastecimento(
  BuildContext context, {
  required VeiculoRepositorio repositorio,
  required RegistrosLocais registros,
  required Veiculo veiculo,
  Abastecimento? abastecimento,
}) async {
  final completo = await _completarVeiculo(context, repositorio, veiculo);
  if (completo == null || !context.mounted) return;
  await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => AbastecimentoPage(
        repositorio: repositorio,
        registros: registros,
        veiculo: completo,
        abastecimento: abastecimento,
      ),
    ),
  );
}

/// Registro e edição de um abastecimento (ABA-01 a ABA-03).
class AbastecimentoPage extends StatefulWidget {
  const AbastecimentoPage({
    required this.repositorio,
    required this.registros,
    required this.veiculo,
    this.abastecimento,
    super.key,
  });

  final VeiculoRepositorio repositorio;
  final RegistrosLocais registros;
  final Veiculo veiculo;

  /// Nulo para um lançamento novo.
  final Abastecimento? abastecimento;

  @override
  State<AbastecimentoPage> createState() => _AbastecimentoPageState();
}

class _AbastecimentoPageState extends State<AbastecimentoPage> {
  late Veiculo _veiculo = widget.veiculo;
  late final _anterior = widget.abastecimento;
  late DateTime _data = _anterior?.dataHora ?? DateTime.now();
  late Combustivel? _combustivel = _anterior?.combustivel ?? _unico(_veiculo);
  late bool _cheio = _anterior?.tanqueCheio ?? true;
  late bool _esqueceu = _anterior?.esqueceuAnterior ?? false;
  late String? _postoId = _anterior?.postoId;
  late String? _posto = _anterior?.posto;
  late bool _correcao = _anterior?.motivoCorrecao != null;
  late final _km = TextEditingController(
    text: _anterior == null ? '' : formatarDecimal(_anterior.km, 0),
  );
  late final _motivo = TextEditingController(text: _anterior?.motivoCorrecao);
  late final _observacao = TextEditingController(text: _anterior?.observacao);
  late final _calculo = CalculoAbastecimento(
    quantidade: _anterior?.quantidadeMilesimos,
    preco: _anterior?.precoMilesimos,
    total: _anterior?.totalCentavos,
  );
  late final Map<CampoValor, TextEditingController> _valores = {
    for (final campo in CampoValor.values)
      campo: TextEditingController(text: _texto(campo)),
  };
  int? _ultimoKm;
  bool _salvando = false;
  bool _alterado = false;
  String? _erro;

  /// Aplica uma mudança feita pela pessoa: sair passa a pedir confirmação.
  void _mudar(VoidCallback mudanca) => setState(() {
    mudanca();
    _alterado = true;
  });

  Future<void> _confirmarDescarte() async {
    final descartar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar alterações?'),
        content: const Text('Os dados preenchidos serão perdidos.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continuar editando'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (descartar == true && mounted) Navigator.pop(context);
  }

  static Combustivel? _unico(Veiculo v) =>
      v.combustiveis.length == 1 ? v.combustiveis.single : null;

  /// Um combustível retirado do veículo continua disponível no lançamento antigo.
  List<Combustivel> get _opcoes => [
    for (final c in Combustivel.values)
      if (_veiculo.combustiveis.contains(c) || c == _anterior?.combustivel) c,
  ];

  String _texto(CampoValor campo) {
    final valor = _calculo[campo];
    return valor == null ? '' : formatarDecimal(valor, campo.casas);
  }

  @override
  void initState() {
    super.initState();
    _carregarUltimaLeitura();
  }

  @override
  void dispose() {
    _km.dispose();
    _motivo.dispose();
    _observacao.dispose();
    for (final c in _valores.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _carregarUltimaLeitura() async {
    try {
      final leituras = await widget.registros.listarLeituras(_veiculo.id);
      if (mounted) setState(() => _ultimoKm = leituras.firstOrNull?.km);
    } catch (_) {
      // Só a dica do campo fica ausente; a validação acontece ao salvar.
    }
  }

  /// O campo em digitação nunca é reescrito.
  void _digitar(CampoValor campo, String texto) => _mudar(() {
    _calculo.informar(campo, lerDecimal(texto, campo.casas));
    for (final outro in CampoValor.values) {
      if (outro != campo) _valores[outro]!.text = _texto(outro);
    }
  });

  Future<void> _trocarVeiculo() async {
    final veiculos = await widget.repositorio.listarAtivos();
    if (!mounted) return;
    final escolhido = await showModalBottomSheet<Veiculo>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Abastecer qual veículo?')),
            for (final v in veiculos)
              ListTile(
                leading: LogoMarca(v.marca, tipo: v.tipo, tamanho: 44),
                title: Text(v.apelido ?? 'Veículo com cadastro incompleto'),
                subtitle: Text(formatarOdometro(v.odometroAtualKm)),
                trailing: v.id == _veiculo.id
                    ? const Icon(Icons.check, color: Visual.azulClaro)
                    : null,
                onTap: () => Navigator.pop(context, v),
              ),
          ],
        ),
      ),
    );
    if (escolhido == null || escolhido.id == _veiculo.id || !mounted) return;
    final veiculo = await _completarVeiculo(
      context,
      widget.repositorio,
      escolhido,
    );
    if (veiculo == null || !mounted) return;
    setState(() {
      _veiculo = veiculo;
      _combustivel = veiculo.combustiveis.contains(_combustivel)
          ? _combustivel
          : _unico(veiculo);
      _ultimoKm = null;
    });
    await _carregarUltimaLeitura();
  }

  Future<void> _escolherPosto() async {
    final escolha = await Navigator.push<PostoEscolhido>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PostosPage(registros: widget.registros, selecionado: _postoId),
      ),
    );
    // Um posto renomeado no seletor reflete aqui.
    final postos = await widget.registros.listarPostos();
    if (!mounted) return;
    setState(() {
      if (escolha != null) {
        _alterado = _alterado || escolha.posto?.id != _postoId;
        _postoId = escolha.posto?.id;
        _posto = escolha.posto?.nome;
      } else {
        _posto =
            postos.where((p) => p.id == _postoId).firstOrNull?.nome ?? _posto;
      }
    });
  }

  Future<void> _salvar({bool confirmouDuplicidade = false}) async {
    final km = lerInteiro(_km.text);
    final quantidade = _calculo[CampoValor.quantidade];
    final preco = _calculo[CampoValor.preco];
    final total = _calculo[CampoValor.total];
    final falta = km == null || km < 0
        ? 'Informe o odômetro.'
        : _combustivel == null
        ? 'Escolha o combustível.'
        : quantidade == null || preco == null || total == null
        ? 'Informe dois entre quantidade, preço e total.'
        : _correcao && _motivo.text.trim().isEmpty
        ? 'Informe o motivo da correção.'
        : null;
    if (falta != null) {
      setState(() => _erro = falta);
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    OdometroRecusado? conflito;
    PossivelDuplicidade? duplicidade;
    try {
      await widget.registros.salvarAbastecimento(
        _veiculo.id,
        DadosAbastecimento(
          dataHora: _data,
          km: km!,
          combustivel: _combustivel!,
          quantidadeMilesimos: quantidade!,
          precoMilesimos: preco!,
          totalCentavos: total!,
          tanqueCheio: _cheio,
          esqueceuAnterior: _esqueceu,
          postoId: _postoId,
          observacao: _observacao.text,
          motivoCorrecao: _correcao ? _motivo.text : null,
        ),
        id: _anterior?.id,
        confirmouDuplicidade: confirmouDuplicidade,
      );
      if (mounted) Navigator.pop(context, true);
      return;
    } on OdometroRecusado catch (e) {
      _erro = mensagemOdometro(e);
      conflito = e;
    } on PossivelDuplicidade catch (e) {
      duplicidade = e;
    } on RegistroInvalido catch (e) {
      _erro = e.mensagem;
    } catch (_) {
      _erro = 'Não foi possível salvar o abastecimento.';
    }
    if (mounted) setState(() => _salvando = false);
    if (!mounted) return;
    if (conflito != null) await _resolverConflito(conflito);
    if (duplicidade != null && mounted) {
      await _confirmarDuplicidade(duplicidade.existente);
    }
  }

  /// O formulário continua preenchido; nada é alterado sem a escolha.
  Future<void> _resolverConflito(OdometroRecusado conflito) async {
    final acao = await mostrarConflitoOdometro(context, conflito);
    if (!mounted) return;
    if (acao == AcaoConflito.corrigir) {
      setState(() => _correcao = true);
    } else if (acao == AcaoConflito.ajustarDataInicial) {
      try {
        await widget.registros.ajustarDataLeituraInicial(
          _veiculo.id,
          conflito.sugestaoDataInicial!,
        );
      } on OdometroRecusado catch (e) {
        if (mounted) setState(() => _erro = mensagemOdometro(e));
        return;
      } on RegistroInvalido catch (e) {
        if (mounted) setState(() => _erro = e.mensagem);
        return;
      }
      if (mounted) await _salvar();
    }
  }

  Future<void> _confirmarDuplicidade(Abastecimento existente) async {
    final salvar = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Possível duplicidade'),
        content: Text(
          'Já existe um abastecimento com o mesmo veículo, dia, odômetro, '
          'combustível e valor: ${formatarOdometro(existente.km)} em '
          '${formatarData(existente.dataHora)} '
          '${formatarHora(existente.dataHora)}, '
          '${formatarReais(existente.totalCentavos)}. '
          'Deseja registrar mesmo assim?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto, false),
            child: const Text('Revisar'),
          ),
          FilledButton(
            key: const Key('salvar_mesmo_assim'),
            onPressed: () => Navigator.pop(contexto, true),
            child: const Text('Salvar mesmo assim'),
          ),
        ],
      ),
    );
    if (salvar == true && mounted) await _salvar(confirmouDuplicidade: true);
  }

  Widget _campoValor(
    CampoValor campo,
    String rotulo, {
    String? prefixo,
    String? sufixo,
  }) => CampoNumero(
    key: Key('campo_${campo.name}'),
    controller: _valores[campo]!,
    rotulo: rotulo,
    casas: campo.casas,
    mascara: true,
    prefixo: prefixo,
    sufixo: sufixo,
    aoMudar: (v) => _digitar(campo, v),
    ajuda: _calculo.calculado == campo ? 'calculado' : null,
    estiloAjuda: const TextStyle(color: Visual.azulClaro),
  );

  Widget _aviso(String texto) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        const Icon(Icons.warning_amber, color: Visual.azulClaro, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(texto)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final unidade = _combustivel?.unidade ?? 'L';
    final capacidade = _combustivel == Combustivel.gnv
        ? _veiculo.capacidadeGnvMilesimosM3
        : _veiculo.capacidadeTanqueMl;
    final quantidade = _calculo[CampoValor.quantidade];
    return PopScope(
      canPop: !_alterado,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu && !_salvando) _confirmarDescarte();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _anterior == null ? 'Novo abastecimento' : 'Editar abastecimento',
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(Visual.margem),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Cartao(
                aoTocar: _anterior == null ? _trocarVeiculo : null,
                filhos: [
                  Row(
                    children: [
                      LogoMarca(
                        _veiculo.marca,
                        tipo: _veiculo.tipo,
                        tamanho: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(_veiculo.apelido ?? 'Veículo')),
                      if (_anterior == null)
                        const Text(
                          'Trocar',
                          style: TextStyle(color: Visual.azulClaro),
                        ),
                    ],
                  ),
                ],
              ),
              CampoDataHora(
                valor: _data,
                aoMudar: (v) => _mudar(() => _data = v),
              ),
              const SizedBox(height: 12),
              CampoNumero(
                key: const Key('campo_km'),
                controller: _km,
                rotulo: 'Odômetro *',
                sufixo: 'km',
                aoMudar: (_) => _mudar(() {}),
                ajuda: _ultimoKm == null
                    ? null
                    : 'Última leitura: ${formatarOdometro(_ultimoKm)}',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final c in _opcoes)
                    ChoiceChip(
                      label: Text(c.rotulo),
                      selected: _combustivel == c,
                      onSelected: (_) => _mudar(() => _combustivel = c),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _campoValor(
                      CampoValor.quantidade,
                      unidade == 'L' ? 'Litros *' : 'm³ *',
                      sufixo: unidade,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _campoValor(
                      CampoValor.preco,
                      'Preço por $unidade *',
                      prefixo: 'R\$ ',
                      sufixo: '/$unidade',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _campoValor(CampoValor.total, 'Total *', prefixo: 'R\$ '),
              if (_calculo.divergente)
                _aviso(
                  'O total difere de quantidade × preço em mais de R\$ 0,05.',
                ),
              if (capacidade != null &&
                  quantidade != null &&
                  quantidade > capacidade)
                _aviso('A quantidade é maior que a capacidade informada.'),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _cheio,
                onChanged: (v) => _mudar(() => _cheio = v ?? false),
                title: const Text('Completei o tanque'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _esqueceu,
                onChanged: (v) => _mudar(() => _esqueceu = v ?? false),
                title: const Text(
                  'Esqueci de registrar o abastecimento anterior',
                ),
                subtitle: const Text(
                  'Este intervalo não entra no cálculo de consumo.',
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(Visual.raio),
                onTap: _escolherPosto,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Posto',
                    suffixIcon: Icon(Icons.chevron_right),
                  ),
                  child: Text(_posto ?? 'Opcional'),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _observacao,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: const [CapitalizarInicio()],
                onChanged: (_) => _mudar(() {}),
                decoration: const InputDecoration(labelText: 'Observação'),
              ),
              if (_correcao) ...[
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _correcao,
                  onChanged: (v) => _mudar(() => _correcao = v ?? false),
                  title: const Text('É uma correção do odômetro'),
                ),
                TextField(
                  key: const Key('campo_motivo'),
                  controller: _motivo,
                  textCapitalization: TextCapitalization.sentences,
                  inputFormatters: const [CapitalizarInicio()],
                  onChanged: (_) => _mudar(() {}),
                  decoration: const InputDecoration(labelText: 'Motivo *'),
                ),
              ],
              if (_erro != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _erro!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: Visual.margem),
              FilledButton(
                onPressed: _salvando ? null : _salvar,
                child: const Text('Salvar abastecimento'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
