import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;

import '../../../nucleo/armazenamento/banco_local.dart';
import '../../veiculos/dados/veiculo_repositorio_local.dart';
import '../../veiculos/dominio/veiculo_regras.dart';

const formatoBackup = 'meusveiculos-backup';
const versaoBackup = 1;
const tamanhoMaximoBackup = 5 * 1024 * 1024;

/// Arquivo que não pode ser restaurado. A mensagem pode ser exibida.
class BackupInvalido implements Exception {
  const BackupInvalido([
    this.mensagem = 'Este arquivo não é um backup válido.',
  ]);
  final String mensagem;
}

/// Contagens de uma restauração (prévia ou efetivada).
class ResumoRestauracao {
  const ResumoRestauracao({
    required this.adicionados,
    required this.substituidos,
    required this.mantidos,
    required this.ignorados,
  });

  final int adicionados;
  final int substituidos;

  /// Já existiam e ficaram como estavam.
  final int mantidos;

  /// Conflito de placa ou registro que não pertence à garagem aberta.
  final int ignorados;
}

/// Exporta e restaura somente a garagem do escopo do repositório. O arquivo
/// não leva identificadores de conta.
class BackupLocal {
  BackupLocal(this._repositorio);

  final VeiculoRepositorioLocal _repositorio;

  BancoLocal get _banco => _repositorio.banco;

  Future<({Uint8List bytes, int total})> exportar({DateTime? agora}) async {
    final consulta = _banco.select(_banco.veiculos)..where(_repositorio.escopo);
    final linhas = await consulta.get();
    final bytes = utf8.encode(
      jsonEncode({
        'formato': formatoBackup,
        'versao': versaoBackup,
        'geradoEm': (agora ?? DateTime.now()).toUtc().toIso8601String(),
        'veiculos': [
          for (final v in linhas)
            {
              'id': v.id,
              'ativo': v.ativo,
              'principal': v.principal,
              'criadoEm': _segundos(v.criadoEm),
              'atualizadoEm': _segundos(v.atualizadoEm),
              'apelido': v.apelido,
              'marca': v.marca,
              'modelo': v.modelo,
              'ano': v.ano,
              'odometroInicialKm': v.odometroInicialKm,
              'placaNormalizada': v.placaNormalizada,
            },
        ],
      }),
    );
    // Nunca entrega um arquivo que a própria restauração recusaria.
    ler(bytes);
    return (bytes: bytes, total: linhas.length);
  }

  static int _segundos(DateTime data) => data.millisecondsSinceEpoch ~/ 1000;

  /// Valida o arquivo inteiro antes de qualquer gravação.
  List<VeiculosCompanion> ler(Uint8List bytes) {
    if (bytes.length > tamanhoMaximoBackup) {
      throw const BackupInvalido('Arquivo grande demais para um backup.');
    }
    final Object? dados;
    try {
      dados = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const BackupInvalido();
    }
    if (dados is! Map<String, dynamic> || dados['formato'] != formatoBackup) {
      throw const BackupInvalido();
    }
    final versao = dados['versao'];
    if (versao is! int || versao < 1) throw const BackupInvalido();
    if (versao > versaoBackup) {
      throw const BackupInvalido(
        'Este backup foi criado por uma versão mais nova do aplicativo.',
      );
    }
    final veiculos = dados['veiculos'];
    if (veiculos is! List) throw const BackupInvalido();

    final ids = <String>{};
    final placas = <String>{};
    return [for (final item in veiculos) _registro(item, ids, placas)];
  }

  VeiculosCompanion _registro(
    Object? item,
    Set<String> ids,
    Set<String> placas,
  ) {
    if (item is! Map<String, dynamic>) throw const BackupInvalido();
    T campo<T>(String nome) {
      final valor = item[nome];
      if (valor is! T) throw const BackupInvalido();
      return valor;
    }

    DateTime data(String nome) {
      final segundos = campo<int>(nome);
      if (segundos < 0 || segundos > 253402300799) {
        throw const BackupInvalido();
      }
      return DateTime.fromMillisecondsSinceEpoch(segundos * 1000);
    }

    final id = campo<String>('id');
    final placa = campo<String?>('placaNormalizada');
    final odometro = campo<int?>('odometroInicialKm');
    if (id.isEmpty ||
        !ids.add(id) ||
        (odometro != null && odometro < 0) ||
        (placa != null &&
            (placa != VeiculoRegras.normalizarPlaca(placa) ||
                VeiculoRegras.placa(placa) != null ||
                !placas.add(placa)))) {
      throw const BackupInvalido();
    }
    return VeiculosCompanion(
      id: Value(id),
      ativo: Value(campo<bool>('ativo')),
      principal: Value(campo<bool>('principal')),
      criadoEm: Value(data('criadoEm')),
      atualizadoEm: Value(data('atualizadoEm')),
      apelido: Value(campo<String?>('apelido')),
      marca: Value(campo<String?>('marca')),
      modelo: Value(campo<String?>('modelo')),
      ano: Value(campo<int?>('ano')),
      odometroInicialKm: Value(odometro),
      placaNormalizada: Value(placa),
    );
  }

  /// Calcula o que [restaurar] faria, sem gravar.
  Future<ResumoRestauracao> prever(
    List<VeiculosCompanion> registros, {
    bool substituir = false,
  }) => _aplicar(registros, substituir: substituir, gravar: false);

  /// Nunca apaga. Grava tudo ou nada.
  Future<ResumoRestauracao> restaurar(
    List<VeiculosCompanion> registros, {
    bool substituir = false,
  }) => _aplicar(registros, substituir: substituir, gravar: true);

  Future<ResumoRestauracao> _aplicar(
    List<VeiculosCompanion> registros, {
    required bool substituir,
    required bool gravar,
  }) => _banco.transaction(() async {
    final tabela = _banco.veiculos;
    final doEscopo = await (_banco.select(
      tabela,
    )..where(_repositorio.escopo)).get();
    final idsDoEscopo = {for (final v in doEscopo) v.id};
    final todos = await _banco.select(tabela).get();
    final idsDeOutros = {for (final v in todos) v.id}..removeAll(idsDoEscopo);
    final donoDaPlaca = {
      for (final v in doEscopo)
        if (v.placaNormalizada != null) v.placaNormalizada!: v.id,
    };
    String? principal = [
      for (final v in doEscopo)
        if (v.ativo && v.principal) v.id,
    ].firstOrNull;

    var adicionados = 0, substituidos = 0, mantidos = 0, ignorados = 0;
    for (final registro in registros) {
      final id = registro.id.value;
      final existe = idsDoEscopo.contains(id);
      final placa = registro.placaNormalizada.value;
      if (idsDeOutros.contains(id)) {
        ignorados++;
        continue;
      }
      if (existe && !substituir) {
        mantidos++;
        continue;
      }
      if (placa != null && (donoDaPlaca[placa] ?? id) != id) {
        ignorados++;
        continue;
      }
      final marcarPrincipal =
          registro.ativo.value &&
          registro.principal.value &&
          (principal == null || principal == id);
      if (marcarPrincipal) {
        principal = id;
      } else if (principal == id) {
        principal = null;
      }
      donoDaPlaca.removeWhere((_, dono) => dono == id);
      if (placa != null) donoDaPlaca[placa] = id;
      existe ? substituidos++ : adicionados++;
      if (!gravar) continue;

      final dados = registro.copyWith(
        principal: Value(marcarPrincipal),
        issuer: Value(_repositorio.issuer),
        subject: Value(_repositorio.subject),
      );
      if (existe) {
        await (_banco.update(
          tabela,
        )..where((t) => t.id.equals(id))).write(dados);
      } else {
        await _banco.into(tabela).insert(dados);
      }
    }
    return ResumoRestauracao(
      adicionados: adicionados,
      substituidos: substituidos,
      mantidos: mantidos,
      ignorados: ignorados,
    );
  });
}
