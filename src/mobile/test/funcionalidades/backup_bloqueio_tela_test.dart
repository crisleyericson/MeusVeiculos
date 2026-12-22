import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/apresentacao/backup_page.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/seletor_arquivos.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';

import 'veiculos/registros_test.dart' show bancoVazio, flex, lancamento;

class _Seletor implements SeletorArquivos {
  Uint8List? arquivo;
  @override
  Future<bool> salvar(String nome, Uint8List bytes) async => true;
  @override
  Future<Uint8List?> abrir() async => arquivo;
}

void main() {
  testWidgets('restauração bloqueada lista o registro e não grava nada', (
    tester,
  ) async {
    final origem = bancoVazio();
    final destino = bancoVazio();
    addTearDown(origem.close);
    addTearDown(destino.close);
    final vo = VeiculoRepositorioLocal(origem);
    final id = await vo.cadastrar(flex('Meu carro'));
    final ro = RegistrosLocais(vo);
    await ro.ajustarDataLeituraInicial(id, DateTime(2026, 11, 1));
    await ro.salvarAbastecimento(
      id,
      lancamento(km: 10400, dataHora: DateTime(2026, 12, 1, 12)),
    );
    final j = jsonDecode(
      utf8.decode((await BackupLocal(vo).exportar()).bytes),
    ) as Map<String, dynamic>;
    final l = (j['leituras'] as List).firstWhere(
      (x) => x['origem'] == 'abastecimento',
    );
    l['km'] = 50; // abaixo da leitura inicial (10.000 km)
    final seletor = _Seletor()
      ..arquivo = Uint8List.fromList(utf8.encode(jsonEncode(j)));

    await tester.pumpWidget(
      MaterialApp(
        home: BackupPage(
          backup: BackupLocal(VeiculoRepositorioLocal(destino)),
          seletor: seletor,
        ),
      ),
    );
    await tester.tap(find.text('Restaurar de um arquivo'));
    await tester.pumpAndSettle();
    expect(find.text('Restauração bloqueada'), findsOneWidget);
    expect(find.text('Registros recusados: 1'), findsOneWidget);
    expect(find.text('Meu carro · Abastecimento'), findsOneWidget);
    expect(find.textContaining('menor que a leitura anterior'), findsOneWidget);
    expect(find.text('Restaurar'), findsNothing);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Restauração bloqueada: 1'), findsOneWidget);
    expect(await VeiculoRepositorioLocal(destino).listarAtivos(), isEmpty);
  });
}
