import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/capitalizacao.dart';
import '../../../nucleo/formatacao/numeros.dart';
import '../../../nucleo/visual/tema.dart';
import '../../veiculos/apresentacao/campo_numero.dart';
import '../../veiculos/apresentacao/formatadores_veiculo.dart';
import '../../veiculos/dados/registros_locais.dart';
import '../../veiculos/dominio/calculo_abastecimento.dart';
import '../../veiculos/dominio/manutencoes.dart';
import '../../veiculos/dominio/registros.dart';
import '../../veiculos/dominio/veiculo.dart';
import '../dados/lembretes_locais.dart';
import '../dados/notificacoes_lembretes.dart';
import '../dominio/lembretes.dart';
import 'escopo_notificacoes.dart';

/// Formulário de criação e edição de lembrete/vencimento (L1, L2, L3, L4).
class CadastroLembretePage extends StatefulWidget {
  const CadastroLembretePage({
    required this.registros,
    required this.veiculo,
    this.lembrete,
    this.notificacoes,
    this.tituloInicial,
    this.categoriaInicial,
    this.manutencaoOrigemIdInicial,
    super.key,
  });

  final RegistrosLocais registros;
  final Veiculo veiculo;
  final Lembrete? lembrete;
  final ServicoNotificacoesLembretes? notificacoes;
  final String? tituloInicial;
  final CategoriaManutencao? categoriaInicial;
  final String? manutencaoOrigemIdInicial;

  @override
  State<CadastroLembretePage> createState() => _CadastroLembretePageState();
}

class _CadastroLembretePageState extends State<CadastroLembretePage> {
  final _titulo = TextEditingController();
  final _observacao = TextEditingController();
  final _odometroAlvo = TextEditingController();
  final _antecedenciaDias = TextEditingController();
  final _antecedenciaKm = TextEditingController();
  final _recorrenciaDias = TextEditingController();
  final _recorrenciaMeses = TextEditingController();
  final _recorrenciaKm = TextEditingController();

  DateTime? _dataAlvo;
  TimeOfDay _horaNotificacao = const TimeOfDay(
    hour: horarioPadraoNotificacaoMinutos ~/ 60,
    minute: horarioPadraoNotificacaoMinutos % 60,
  );
  bool _usarAntecedenciaDias = true;
  bool _usarAntecedenciaKm = true;
  CategoriaManutencao? _categoria;
  bool _salvando = false;
  String? _erro;

  bool get _editando => widget.lembrete != null;

  @override
  void initState() {
    super.initState();
    final l = widget.lembrete;
    if (l != null) {
      _titulo.text = l.titulo;
      _observacao.text = l.observacao ?? '';
      _dataAlvo = l.dataAlvo;
      _horaNotificacao = TimeOfDay(
        hour: l.horaNotificacaoMinutos ~/ 60,
        minute: l.horaNotificacaoMinutos % 60,
      );
      if (l.odometroAlvoKm != null) {
        _odometroAlvo.text = formatarDecimal(l.odometroAlvoKm!, 0);
      }
      _usarAntecedenciaDias = l.antecedenciaDias != null;
      _antecedenciaDias.text =
          (l.antecedenciaDias ?? antecedenciaPadraoDias).toString();
      _usarAntecedenciaKm = l.antecedenciaKm != null;
      _antecedenciaKm.text = formatarDecimal(
        l.antecedenciaKm ?? antecedenciaPadraoKm,
        0,
      );
      if (l.recorrenciaDias != null) {
        _recorrenciaDias.text = l.recorrenciaDias.toString();
      }
      if (l.recorrenciaMeses != null) {
        _recorrenciaMeses.text = l.recorrenciaMeses.toString();
      }
      if (l.recorrenciaKm != null) {
        _recorrenciaKm.text = formatarDecimal(l.recorrenciaKm!, 0);
      }
      _categoria = l.categoriaManutencao;
    } else {
      if (widget.tituloInicial != null) {
        _titulo.text = widget.tituloInicial!;
      }
      _categoria = widget.categoriaInicial;
      _antecedenciaDias.text = antecedenciaPadraoDias.toString();
      _antecedenciaKm.text = formatarDecimal(antecedenciaPadraoKm, 0);
    }
  }

  @override
  void dispose() {
    _titulo.dispose();
    _observacao.dispose();
    _odometroAlvo.dispose();
    _antecedenciaDias.dispose();
    _antecedenciaKm.dispose();
    _recorrenciaDias.dispose();
    _recorrenciaMeses.dispose();
    _recorrenciaKm.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final hoje = DateTime.now();
    final inicial = _dataAlvo ?? hoje.add(const Duration(days: 30));
    final escolhida = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(2000),
      lastDate: DateTime(hoje.year + 25),
    );
    if (escolhida != null && mounted) {
      setState(() => _dataAlvo = DateTime(escolhida.year, escolhida.month, escolhida.day));
    }
  }

  Future<void> _escolherHorario() async {
    final escolhido = await showTimePicker(
      context: context,
      initialTime: _horaNotificacao,
    );
    if (escolhido != null && mounted) {
      setState(() => _horaNotificacao = escolhido);
    }
  }

  String _formatarHora(TimeOfDay hora) =>
      '${hora.hour.toString().padLeft(2, '0')}:${hora.minute.toString().padLeft(2, '0')}';

  Future<void> _salvar() async {
    final odometroAlvo = _odometroAlvo.text.trim().isEmpty
        ? null
        : lerInteiro(_odometroAlvo.text);
    final antDias = !_usarAntecedenciaDias
        ? null
        : lerInteiro(_antecedenciaDias.text);
    final antKm = !_usarAntecedenciaKm
        ? null
        : lerInteiro(_antecedenciaKm.text);
    final recDias = _recorrenciaDias.text.trim().isEmpty
        ? null
        : lerInteiro(_recorrenciaDias.text);
    final recMeses = _recorrenciaMeses.text.trim().isEmpty
        ? null
        : lerInteiro(_recorrenciaMeses.text);
    final recKm = _recorrenciaKm.text.trim().isEmpty
        ? null
        : lerInteiro(_recorrenciaKm.text);

    if (_titulo.text.trim().isEmpty) {
      setState(() => _erro = 'Informe o título do lembrete.');
      return;
    }
    if (_dataAlvo == null && odometroAlvo == null) {
      setState(
        () => _erro = 'Informe uma data alvo, um odômetro alvo ou ambos.',
      );
      return;
    }
    if (_usarAntecedenciaDias && (antDias == null || antDias < 1)) {
      setState(
        () => _erro = 'Informe uma antecedência em dias válida (mínimo 1).',
      );
      return;
    }
    if (_usarAntecedenciaKm && (antKm == null || antKm < 1)) {
      setState(
        () => _erro = 'Informe uma antecedência em km válida (mínimo 1).',
      );
      return;
    }

    setState(() {
      _salvando = true;
      _erro = null;
    });

    final locais = LembretesLocais(widget.registros);
    final notificacoes =
        widget.notificacoes ??
        EscopoNotificacoesLembretes.talvezDe(context) ??
        ServicoNotificacoesLembretes(locais, AgendadorNotificacoesAndroid());

    try {
      final id = await locais.salvar(
        widget.veiculo.id,
        DadosLembrete(
          titulo: _titulo.text,
          observacao: _observacao.text,
          dataAlvo: _dataAlvo,
          horaNotificacaoMinutos:
              _horaNotificacao.hour * 60 + _horaNotificacao.minute,
          odometroAlvoKm: odometroAlvo,
          antecedenciaDias: _dataAlvo == null ? null : antDias,
          antecedenciaKm: odometroAlvo == null ? null : antKm,
          recorrenciaDias: recDias,
          recorrenciaMeses: recMeses,
          recorrenciaKm: recKm,
          categoriaManutencao: _categoria,
          manutencaoOrigemId:
              widget.lembrete?.manutencaoOrigemId ??
              widget.manutencaoOrigemIdInicial,
        ),
        id: widget.lembrete?.id,
      );
      final salvo = await locais.buscarPorId(id);
      if (salvo != null) {
        final nome =
            widget.veiculo.apelido ??
            widget.veiculo.modelo ??
            widget.veiculo.placaNormalizada;
        await notificacoes.inicializar(solicitarPermissao: true);
        await notificacoes.agendarParaLembrete(salvo, nomeVeiculo: nome);
        if (salvo.odometroAlvoKm != null) {
          await notificacoes.reavaliarPorOdometro(
            widget.veiculo.id,
            nomeVeiculo: nome,
          );
        }
      }
      if (mounted) {
        if (Navigator.canPop(context)) {
          Navigator.pop(context, true);
          return;
        }
        setState(() => _salvando = false);
      }
      return;
    } on RegistroInvalido catch (e) {
      _erro = e.mensagem;
    } catch (_) {
      _erro = 'Não foi possível salvar o lembrete.';
    }
    if (mounted) setState(() => _salvando = false);
  }

  @override
  Widget build(BuildContext context) {
    const secundario = TextStyle(color: Visual.secundario);
    final odometroAtual = widget.veiculo.odometroAtualKm;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar lembrete' : 'Novo lembrete'),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: FilledButton(
            key: const Key('botao_salvar_lembrete'),
            onPressed: _salvando ? null : _salvar,
            child: _salvando
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Salvar lembrete'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(Visual.margem),
        children: [
          if (_erro != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _erro!,
                style: const TextStyle(color: Visual.erro),
              ),
            ),
          CampoTexto(
            key: const Key('campo_titulo_lembrete'),
            controller: _titulo,
            rotulo: 'Título (ex.: Troca de óleo, IPVA, Seguro)',
          ),
          const SizedBox(height: 16),
          const Text(
            'Critérios de vencimento (preencha data, km ou ambos)',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  key: const Key('campo_data_alvo_lembrete'),
                  borderRadius: BorderRadius.circular(Visual.raio),
                  onTap: _escolherData,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Data alvo'),
                    child: Text(
                      _dataAlvo == null
                          ? 'Não definida'
                          : formatarData(_dataAlvo!),
                    ),
                  ),
                ),
              ),
              if (_dataAlvo != null)
                IconButton(
                  tooltip: 'Limpar data',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _dataAlvo = null),
                ),
              const SizedBox(width: 8),
              SizedBox(
                width: 112,
                child: InkWell(
                  key: const Key('campo_hora_lembrete'),
                  borderRadius: BorderRadius.circular(Visual.raio),
                  onTap: _escolherHorario,
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Horário'),
                    child: Text(_formatarHora(_horaNotificacao)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          CampoNumero(
            key: const Key('campo_odometro_alvo_lembrete'),
            controller: _odometroAlvo,
            rotulo: 'Odômetro alvo',
            sufixo: 'km',
            ajuda: odometroAtual == null
                ? null
                : 'Odômetro atual: ${formatarOdometro(odometroAtual)}',
          ),
          const SizedBox(height: 20),
          const Text(
            'Avisar com antecedência',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Antecedência por data'),
            subtitle: const Text('Padrão: 7 dias antes', style: secundario),
            value: _usarAntecedenciaDias,
            onChanged: (v) => setState(() => _usarAntecedenciaDias = v),
          ),
          if (_usarAntecedenciaDias)
            CampoNumero(
              key: const Key('campo_antecedencia_dias'),
              controller: _antecedenciaDias,
              rotulo: 'Dias de antecedência',
              sufixo: 'dias',
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Antecedência por odômetro'),
            subtitle: const Text('Padrão: 200 km antes', style: secundario),
            value: _usarAntecedenciaKm,
            onChanged: (v) => setState(() => _usarAntecedenciaKm = v),
          ),
          if (_usarAntecedenciaKm)
            CampoNumero(
              key: const Key('campo_antecedencia_km'),
              controller: _antecedenciaKm,
              rotulo: 'Quilômetros de antecedência',
              sufixo: 'km',
            ),
          const SizedBox(height: 16),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            initiallyExpanded:
                _recorrenciaDias.text.isNotEmpty ||
                _recorrenciaMeses.text.isNotEmpty ||
                _recorrenciaKm.text.isNotEmpty,
            title: const Text(
              'Recorrência (opcional)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Ao concluir, cria automaticamente o próximo lembrete',
              style: secundario,
            ),
            children: [
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: CampoNumero(
                      key: const Key('campo_recorrencia_meses'),
                      controller: _recorrenciaMeses,
                      rotulo: 'A cada meses',
                      sufixo: 'meses',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CampoNumero(
                      key: const Key('campo_recorrencia_dias'),
                      controller: _recorrenciaDias,
                      rotulo: 'A cada dias',
                      sufixo: 'dias',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              CampoNumero(
                key: const Key('campo_recorrencia_km'),
                controller: _recorrenciaKm,
                rotulo: 'A cada km',
                sufixo: 'km',
              ),
              const SizedBox(height: 8),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<CategoriaManutencao?>(
            initialValue: _categoria,
            decoration: const InputDecoration(
              labelText: 'Categoria de manutenção (opcional)',
            ),
            items: [
              const DropdownMenuItem<CategoriaManutencao?>(
                value: null,
                child: Text('Sem vínculo de categoria'),
              ),
              for (final c in CategoriaManutencao.values)
                DropdownMenuItem<CategoriaManutencao?>(
                  value: c,
                  child: Text(c.rotulo),
                ),
            ],
            onChanged: (v) => setState(() => _categoria = v),
          ),
          const SizedBox(height: 12),
          CampoTexto(
            key: const Key('campo_observacao_lembrete'),
            controller: _observacao,
            maxLinhas: 3,
            rotulo: 'Observação (opcional)',
          ),
        ],
      ),
    );
  }
}
