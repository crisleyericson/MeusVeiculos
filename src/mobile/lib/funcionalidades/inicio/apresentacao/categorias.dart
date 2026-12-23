import 'package:flutter/material.dart';

import '../dominio/historico.dart';

/// Cor e ícone de cada categoria do histórico. A cor sempre vem com ícone e
/// rótulo, nunca sozinha.
class EstiloCategoria {
  const EstiloCategoria(this.cor, this.icone);
  final Color cor;
  final IconData icone;
}

const estiloAbastecimento = EstiloCategoria(
  Color(0xFFFBBF24),
  Icons.local_gas_station,
);
const estiloManutencao = EstiloCategoria(Color(0xFFFB923C), Icons.build);

/// Saída de dinheiro (vermelho) e entrada (verde): sempre com ícone e rótulo.
const estiloDespesa = EstiloCategoria(
  Color(0xFFF87171),
  Icons.payments_outlined,
);
const estiloReceita = EstiloCategoria(
  Color(0xFF34D399),
  Icons.savings_outlined,
);
const estiloOdometro = EstiloCategoria(Color(0xFF94A3B8), Icons.speed);

EstiloCategoria estiloDe(CategoriaHistorico categoria) => switch (categoria) {
  CategoriaHistorico.abastecimento => estiloAbastecimento,
  CategoriaHistorico.manutencao => estiloManutencao,
  CategoriaHistorico.despesa => estiloDespesa,
  CategoriaHistorico.receita => estiloReceita,
  CategoriaHistorico.odometro => estiloOdometro,
};

/// Cores dos indicadores do mês.
const corGasto = Color(0xFFFBBF24);
const corDistancia = Color(0xFF60A5FA);
const corConsumo = Color(0xFF34D399);
const corAutonomia = Color(0xFF22D3EE);
const corEntreCompletos = Color(0xFFA78BFA);
