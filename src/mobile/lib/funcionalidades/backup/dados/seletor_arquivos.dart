import 'package:flutter/services.dart';

import 'backup_local.dart';

/// Acesso a arquivos escolhidos pela pessoa (seletor do sistema).
abstract interface class SeletorArquivos {
  /// Falso quando a pessoa cancela.
  Future<bool> salvar(String nome, Uint8List bytes);

  /// Nulo quando a pessoa cancela.
  Future<Uint8List?> abrir();
}

/// Seletor do Android (ver `ArquivosActivity`).
class SeletorArquivosSistema implements SeletorArquivos {
  const SeletorArquivosSistema();

  static const _canal = MethodChannel('meusveiculos/arquivos');

  @override
  Future<bool> salvar(String nome, Uint8List bytes) async =>
      await _canal.invokeMethod<bool>('salvar', {
        'nome': nome,
        'bytes': bytes,
      }) ??
      false;

  @override
  Future<Uint8List?> abrir() async {
    try {
      return await _canal.invokeMethod<Uint8List>('abrir', {
        'maximo': tamanhoMaximoBackup,
      });
    } on PlatformException catch (e) {
      if (e.code != 'grande_demais') rethrow;
      throw const BackupInvalido('Arquivo grande demais para um backup.');
    }
  }
}
