import 'package:drift/drift.dart' show Expression, OrderingTerm, Value;
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../../nucleo/armazenamento/banco_local.dart' hide Veiculo;
import '../dominio/veiculo.dart';
import '../dominio/veiculo_repositorio.dart';

/// Adaptador local do [VeiculoRepositorio] sobre Drift/SQLite.
///
/// Os tipos gerados pelo Drift ficam restritos a este arquivo; o contrato
/// devolve apenas entidades de dominio.
class VeiculoRepositorioLocal implements VeiculoRepositorio {
  VeiculoRepositorioLocal(
    this._banco, {
    this.antesDeMarcarPrincipal,
    this.issuer,
    this.subject,
  }) {
    if ((issuer == null) != (subject == null) ||
        (issuer != null && (issuer!.isEmpty || subject!.isEmpty))) {
      throw ArgumentError('Identidade incompleta');
    }
  }

  final BancoLocal _banco;
  BancoLocal get banco => _banco;
  final String? issuer;
  final String? subject;

  /// Restringe consultas e alterações à identidade deste repositório.
  Expression<bool> escopo($VeiculosTable t) => issuer == null
      ? Expression.and([t.issuer.isNull(), t.subject.isNull()])
      : Expression.and([t.issuer.equals(issuer!), t.subject.equals(subject!)]);

  Future<int> contarLegados() async {
    final linhas =
        await (_banco.select(_banco.veiculos)..where(
              (t) => Expression.and([t.issuer.isNull(), t.subject.isNull()]),
            ))
            .get();
    return linhas.length;
  }

  /// Exige confirmação na camada chamadora. Não associa automaticamente dados legados.
  Future<int> vincularLegados({required bool confirmado}) async {
    if (!confirmado || issuer == null || subject == null) {
      throw StateError('Confirmação e identidade são necessárias');
    }
    return _banco.transaction(
      () async =>
          (_banco.update(_banco.veiculos)..where(
                (t) => Expression.and([t.issuer.isNull(), t.subject.isNull()]),
              ))
              .write(
                VeiculosCompanion(
                  issuer: Value(issuer),
                  subject: Value(subject),
                ),
              ),
    );
  }

  /// Hook para injetar uma falha no meio da transacao de
  /// [definirPrincipal] em testes (ex.: validar rollback). Nao deve ser
  /// usado em codigo de producao.
  @visibleForTesting
  final void Function()? antesDeMarcarPrincipal;

  @override
  Future<String> cadastrar(CadastroVeiculo cadastro) async {
    final id = gerarIdOpaco();
    try {
      await _banco
          .into(_banco.veiculos)
          .insert(
            VeiculosCompanion.insert(
              id: id,
              issuer: Value(issuer),
              subject: Value(subject),
              apelido: Value(cadastro.apelido),
              marca: Value(cadastro.marca),
              modelo: Value(cadastro.modelo),
              ano: Value(cadastro.ano),
              odometroInicialKm: Value(cadastro.odometroInicialKm),
              placaNormalizada: Value(cadastro.placaNormalizada),
            ),
          );
    } catch (e) {
      // Em producao o banco roda num isolate de fundo (drift_flutter); nesse
      // caso o Drift propaga as excecoes do isolate como DriftRemoteException
      // envolvendo a SqliteException real em `remoteCause`. Sem este
      // desembrulho, `e` chega como DriftRemoteException e a checagem abaixo
      // nunca casava, fazendo a duplicidade de placa cair no erro generico.
      final causa = e is DriftRemoteException ? e.remoteCause : e;
      if (causa is SqliteException &&
          causa.extendedResultCode == 2067 &&
          causa.message.contains('placa_normalizada')) {
        throw PlacaDuplicada();
      }
      rethrow;
    }
    return id;
  }

  @override
  Future<void> atualizar(String id, CadastroVeiculo cadastro) async {
    try {
      final alteradas =
          await (_banco.update(
            _banco.veiculos,
          )..where((t) => Expression.and([t.id.equals(id), escopo(t)]))).write(
            VeiculosCompanion(
              apelido: Value(cadastro.apelido),
              marca: Value(cadastro.marca),
              modelo: Value(cadastro.modelo),
              ano: Value(cadastro.ano),
              odometroInicialKm: Value(cadastro.odometroInicialKm),
              placaNormalizada: Value(cadastro.placaNormalizada),
              atualizadoEm: Value(DateTime.now()),
            ),
          );
      if (alteradas == 0) throw StateError('Veículo não encontrado.');
    } catch (e) {
      final causa = e is DriftRemoteException ? e.remoteCause : e;
      if (causa is SqliteException &&
          causa.extendedResultCode == 2067 &&
          causa.message.contains('placa_normalizada')) {
        throw PlacaDuplicada();
      }
      rethrow;
    }
  }

  @override
  Future<void> definirPrincipal(String id) async {
    await _banco.transaction(() async {
      await (_banco.update(_banco.veiculos)
            ..where((t) => Expression.and([t.ativo.equals(true), escopo(t)])))
          .write(const VeiculosCompanion(principal: Value(false)));
      antesDeMarcarPrincipal?.call();
      final alteradas =
          await (_banco.update(_banco.veiculos)..where(
                (t) => Expression.and([
                  t.id.equals(id),
                  t.ativo.equals(true),
                  escopo(t),
                ]),
              ))
              .write(const VeiculosCompanion(principal: Value(true)));
      if (alteradas == 0) throw StateError('Veículo ativo não encontrado.');
    });
  }

  @override
  Future<List<Veiculo>> listarAtivos() => _listar(true);

  @override
  Future<List<Veiculo>> listarInativos() => _listar(false);

  Future<List<Veiculo>> _listar(bool ativo) async {
    final consulta = _banco.select(_banco.veiculos)
      ..where((t) => Expression.and([t.ativo.equals(ativo), escopo(t)]))
      ..orderBy([
        (t) => OrderingTerm.asc(t.apelido),
        (t) => OrderingTerm.asc(t.id),
      ]);
    final linhas = await consulta.get();
    return [
      for (final linha in linhas)
        Veiculo(
          id: linha.id,
          ativo: linha.ativo,
          principal: linha.principal,
          apelido: linha.apelido,
          marca: linha.marca,
          modelo: linha.modelo,
          ano: linha.ano,
          odometroInicialKm: linha.odometroInicialKm,
          placaNormalizada: linha.placaNormalizada,
        ),
    ];
  }

  @override
  Future<void> inativar(String id) async {
    await _banco.transaction(() async {
      final alteradas =
          await (_banco.update(_banco.veiculos)..where(
                (t) => Expression.and([
                  t.id.equals(id),
                  t.ativo.equals(true),
                  escopo(t),
                ]),
              ))
              .write(
                const VeiculosCompanion(
                  ativo: Value(false),
                  principal: Value(false),
                ),
              );
      if (alteradas == 0) throw StateError('Veículo ativo não encontrado.');
    });
  }

  @override
  Future<void> recuperar(String id) async {
    final alteradas =
        await (_banco.update(_banco.veiculos)..where(
              (t) => Expression.and([
                t.id.equals(id),
                t.ativo.equals(false),
                escopo(t),
              ]),
            ))
            .write(
              const VeiculosCompanion(
                ativo: Value(true),
                principal: Value(false),
              ),
            );
    if (alteradas == 0) throw StateError('Veículo inativo não encontrado.');
  }
}
