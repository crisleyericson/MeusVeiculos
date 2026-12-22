import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/limites_data.dart';
import '../../../nucleo/visual/tema.dart';
import '../dominio/marcas.dart';
import '../dominio/registros.dart';
import 'formatadores_veiculo.dart';

/// Logo do fabricante sobre círculo claro (D10); sem logo, a inicial.
class LogoMarca extends StatelessWidget {
  const LogoMarca(this.marca, {this.tipo, this.tamanho = 52, super.key});

  final String? marca;

  /// Escolhe a variante do logotipo (carro ou moto); nulo usa a padrão.
  final TipoVeiculo? tipo;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final encontrada = buscarMarca(marca);
    final nome = marca?.trim() ?? '';
    final logo = encontrada?.logoPara(tipo);
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: logo == null ? Visual.elevada : Visual.texto,
        border: logo == null ? Border.all(color: Visual.borda) : null,
      ),
      child: logo != null
          ? Image.asset(
              'assets/marcas/$logo.png',
              width: tamanho * 0.66,
              height: tamanho * 0.66,
              filterQuality: FilterQuality.medium,
              semanticLabel: 'Logotipo ${encontrada!.nome}',
            )
          : nome.isEmpty
          ? Icon(Icons.directions_car_outlined, size: tamanho * 0.55)
          : ExcludeSemantics(
              child: Text(
                nome.substring(0, 1).toUpperCase(),
                style: TextStyle(
                  fontSize: tamanho * 0.36,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
    );
  }
}

/// Bloco de informação em superfície arredondada.
class Cartao extends StatelessWidget {
  const Cartao({required this.filhos, this.aoTocar, super.key});

  final List<Widget> filhos;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Visual.superficie,
      borderRadius: BorderRadius.circular(Visual.raio),
      child: InkWell(
        borderRadius: BorderRadius.circular(Visual.raio),
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(Visual.espaco),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: filhos,
          ),
        ),
      ),
    ),
  );
}

/// Data e hora escolhidas pelo sistema; nunca futuras.
class CampoDataHora extends StatelessWidget {
  const CampoDataHora({required this.valor, required this.aoMudar, super.key});

  final DateTime valor;
  final ValueChanged<DateTime> aoMudar;

  Future<void> _escolherData(BuildContext context) async {
    final data = await showDatePicker(
      context: context,
      initialDate: valor,
      firstDate: primeiraDataPermitida,
      lastDate: DateTime.now(),
    );
    if (data == null) return;
    aoMudar(
      DateTime(data.year, data.month, data.day, valor.hour, valor.minute),
    );
  }

  Future<void> _escolherHora(BuildContext context) async {
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(valor),
    );
    if (hora == null) return;
    aoMudar(
      DateTime(valor.year, valor.month, valor.day, hora.hour, hora.minute),
    );
  }

  Widget _campo(String rotulo, String texto, VoidCallback aoTocar) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(Visual.raio),
      onTap: aoTocar,
      child: InputDecorator(
        decoration: InputDecoration(labelText: rotulo),
        child: Text(texto),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _campo('Data *', formatarData(valor), () => _escolherData(context)),
      const SizedBox(width: 12),
      _campo('Hora *', formatarHora(valor), () => _escolherHora(context)),
    ],
  );
}
