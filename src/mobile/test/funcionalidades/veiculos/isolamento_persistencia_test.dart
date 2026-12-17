import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

void main() {
  test(
    'bancos em diretórios temporários distintos não compartilham dados',
    () async {
      final diretorio = await Directory.systemTemp.createTemp(
        'garagem_isolamento_',
      );
      final arquivoA = File(
        '${diretorio.path}${Platform.pathSeparator}a.sqlite',
      );
      final arquivoB = File(
        '${diretorio.path}${Platform.pathSeparator}b.sqlite',
      );
      try {
        final bancoA = BancoLocal.comExecutor(NativeDatabase(arquivoA));
        try {
          await bancoA.inserirVeiculo();
        } finally {
          await bancoA.close();
        }
        final bancoB = BancoLocal.comExecutor(NativeDatabase(arquivoB));
        try {
          expect(await bancoB.select(bancoB.veiculos).get(), isEmpty);
        } finally {
          await bancoB.close();
        }
        final reaberto = BancoLocal.comExecutor(NativeDatabase(arquivoA));
        try {
          expect(await reaberto.select(reaberto.veiculos).get(), hasLength(1));
        } finally {
          await reaberto.close();
        }
      } finally {
        await diretorio.delete(recursive: true);
      }
      expect(await diretorio.exists(), isFalse);
    },
  );
}
