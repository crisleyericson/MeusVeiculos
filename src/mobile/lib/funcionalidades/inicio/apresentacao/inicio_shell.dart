import 'package:flutter/material.dart';

import '../../../nucleo/visual/tema.dart';
import '../../veiculos/apresentacao/estado_garagem.dart';
import '../../veiculos/apresentacao/garagem_page.dart';
import '../../veiculos/apresentacao/postos_page.dart';
import '../../veiculos/dados/registros_locais.dart';
import '../../veiculos/dominio/veiculo_repositorio.dart';
import 'inicio_page.dart';

const chaveBarraInferior = Key('barra_inferior');
const chaveBotaoCentral = Key('botao_central');

/// Casca do aplicativo: Histórico e Garagem, com navegação inferior e botão
/// central de inclusão rápida.
class InicioShell extends StatefulWidget {
  const InicioShell({
    required this.controlador,
    required this.repositorio,
    required this.registros,
    this.aoAbrirPerfil,
    this.aoAbrirConta,
    this.aoAbrirBackup,
    this.avisos = const [],
    super.key,
  });

  final ControladorGaragem controlador;
  final VeiculoRepositorio repositorio;
  final RegistrosLocais registros;
  final VoidCallback? aoAbrirPerfil;
  final VoidCallback? aoAbrirConta;
  final VoidCallback? aoAbrirBackup;
  final List<Widget> avisos;

  @override
  State<InicioShell> createState() => _InicioShellState();
}

class _InicioShellState extends State<InicioShell> {
  int _aba = 0;
  final _inicio = GlobalKey<InicioPageState>();

  Future<void> _abrirPostos() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => PostosPage(registros: widget.registros),
      ),
    );
    // Os nomes de posto do histórico podem ter mudado.
    if (mounted) await _inicio.currentState?.atualizar();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _aba,
      children: [
        Column(
          children: [
            ...widget.avisos,
            Expanded(
              child: InicioPage(
                key: _inicio,
                controlador: widget.controlador,
                repositorio: widget.repositorio,
                registros: widget.registros,
                aoAbrirGaragem: () => setState(() => _aba = 1),
              ),
            ),
          ],
        ),
        GaragemPage(
          controlador: widget.controlador,
          repositorio: widget.repositorio,
          registros: widget.registros,
          aoAbrirPerfil: widget.aoAbrirPerfil,
          aoAbrirConta: widget.aoAbrirConta,
          aoAbrirBackup: widget.aoAbrirBackup,
          avisos: widget.avisos,
        ),
      ],
    ),
    bottomNavigationBar: _Barra(
      aba: _aba,
      aoEscolher: (i) {
        setState(() => _aba = i);
        if (i == 0) _inicio.currentState?.atualizar();
      },
      aoIncluir: () {
        if (_aba != 0) setState(() => _aba = 0);
        _inicio.currentState?.abrirInclusao();
      },
      aoAbrirPostos: _abrirPostos,
      aoAbrirBackup: widget.aoAbrirBackup,
    ),
  );
}

class _Barra extends StatelessWidget {
  const _Barra({
    required this.aba,
    required this.aoEscolher,
    required this.aoIncluir,
    required this.aoAbrirPostos,
    required this.aoAbrirBackup,
  });

  final int aba;
  final ValueChanged<int> aoEscolher;
  final VoidCallback aoIncluir;
  final VoidCallback aoAbrirPostos;
  final VoidCallback? aoAbrirBackup;

  @override
  Widget build(BuildContext context) => Material(
    key: chaveBarraInferior,
    color: Visual.superficie,
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 72,
        child: Row(
          children: [
            _Item(Icons.timeline, 'Histórico', aba == 0, () => aoEscolher(0)),
            _Item(
              Icons.garage_outlined,
              'Garagem',
              aba == 1,
              () => aoEscolher(1),
            ),
            Expanded(
              child: Center(
                child: Semantics(
                  button: true,
                  label: 'Incluir lançamento',
                  child: Material(
                    key: chaveBotaoCentral,
                    color: Visual.azul,
                    shape: const CircleBorder(),
                    elevation: 4,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: aoIncluir,
                      child: const SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(Icons.add, size: 30),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _Item(
              Icons.local_gas_station_outlined,
              'Postos',
              false,
              aoAbrirPostos,
            ),
            if (aoAbrirBackup != null)
              _Item(Icons.save_alt, 'Backup', false, aoAbrirBackup!)
            else
              const Spacer(),
          ],
        ),
      ),
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item(this.icone, this.rotulo, this.ativo, this.aoTocar);

  final IconData icone;
  final String rotulo;
  final bool ativo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cor = ativo ? Visual.azulClaro : Visual.secundario;
    return Expanded(
      child: InkWell(
        onTap: aoTocar,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
              decoration: BoxDecoration(
                color: ativo ? const Color(0xFF0B2A66) : null,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icone, color: cor, size: 23),
            ),
            const SizedBox(height: 3),
            Text(
              rotulo,
              style: TextStyle(
                color: cor,
                fontSize: 12,
                fontWeight: ativo ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
