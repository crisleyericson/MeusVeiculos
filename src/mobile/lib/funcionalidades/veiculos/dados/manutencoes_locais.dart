import 'package:drift/drift.dart'
    show BooleanExpressionOperators, OrderingTerm, Value;

import '../../../nucleo/armazenamento/banco_local.dart' hide Veiculo;
import '../dominio/manutencoes.dart';
import '../dominio/registros.dart';
import 'registros_locais.dart';

/// Manutenções da garagem aberta. Cada manutenção tem uma leitura de odômetro
/// vinculada, gravada na mesma transação e sujeita às mesmas regras de
/// sequência, conflito e correção dos demais lançamentos.
class ManutencoesLocais {
  const ManutencoesLocais(this._registros);

  final RegistrosLocais _registros;

  BancoLocal get _banco => _registros.banco;

  /// Do mais recente para o mais antigo, sem as excluídas.
  Future<List<Manutencao>> listar(String veiculoId) async {
    final linhas =
        await (_banco.select(_banco.manutencoes)
              ..where(
                (t) =>
                    t.veiculoId.equals(veiculoId) &
                    t.excluidoEm.isNull() &
                    _registros.veiculos.escopoDe(t.issuer, t.subject),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.dataHora),
                (t) => OrderingTerm.desc(t.criadoEm),
              ]))
            .get();
    final leituras = {
      for (final l
          in await (_banco.select(_banco.leiturasOdometro)..where(
                (t) =>
                    t.veiculoId.equals(veiculoId) &
                    t.manutencaoId.isNotNull() &
                    t.excluidoEm.isNull(),
              ))
              .get())
        l.manutencaoId!: l,
    };
    return [
      for (final m in linhas)
        Manutencao(
          id: m.id,
          veiculoId: m.veiculoId,
          dataHora: m.dataHora,
          km: leituras[m.id]?.km ?? 0,
          tipo: TipoManutencao.porNome(m.tipo) ?? TipoManutencao.corretiva,
          categoria:
              CategoriaManutencao.porNome(m.categoria) ??
              CategoriaManutencao.outros,
          totalCentavos: m.totalCentavos,
          descricao: m.descricao,
          pecasCentavos: m.pecasCentavos,
          maoDeObraCentavos: m.maoDeObraCentavos,
          oficina: m.oficina,
          observacao: m.observacao,
          motivoCorrecao: leituras[m.id]?.motivoCorrecao,
        ),
    ];
  }

  /// Cria ou, com [id], edita a manutenção e a leitura que ela gera.
  Future<String> salvar(
    String veiculoId,
    DadosManutencao dados, {
    String? id,
  }) => _banco
      .transaction(() async {
        await _registros.exigirVeiculo(veiculoId);
        final data = _registros.normalizarDataHora(dados.dataHora);
        final valores = [
          dados.totalCentavos,
          dados.pecasCentavos,
          dados.maoDeObraCentavos,
        ];
        if (valores.any((v) => v != null && v < 0)) {
          throw const RegistroInvalido('Os valores não podem ser negativos.');
        }
        final descricao = RegistrosLocais.textoOpcional(dados.descricao);
        if (dados.categoria == CategoriaManutencao.outros &&
            descricao == null) {
          throw const RegistroInvalido('Descreva o serviço em "Outros".');
        }
        final anterior = id == null
            ? null
            : await (_banco.select(_banco.manutencoes)..where(
                    (t) =>
                        t.id.equals(id) &
                        t.veiculoId.equals(veiculoId) &
                        t.excluidoEm.isNull() &
                        _registros.veiculos.escopoDe(t.issuer, t.subject),
                  ))
                  .getSingleOrNull();
        if (id != null && anterior == null) {
          throw const RegistroInvalido('Manutenção não encontrada.');
        }
        final leitura = id == null
            ? null
            : await (_banco.select(
                _banco.leiturasOdometro,
              )..where((t) => t.manutencaoId.equals(id))).getSingleOrNull();
        final motivo = RegistrosLocais.textoOpcional(dados.motivoCorrecao);
        // Editar outro campo não reavalia uma leitura já aceita.
        if (leitura == null ||
            leitura.km != dados.km ||
            leitura.dataHora != data) {
          await _registros.validarLeitura(
            veiculoId,
            dados.km,
            data,
            motivoCorrecao: motivo,
            ignorarId: leitura?.id,
          );
        }

        final registro = id ?? gerarIdOpaco();
        final agora = _registros.agora();
        final campos = ManutencoesCompanion(
          dataHora: Value(data),
          tipo: Value(dados.tipo.name),
          categoria: Value(dados.categoria.name),
          descricao: Value(descricao),
          pecasCentavos: Value(dados.pecasCentavos),
          maoDeObraCentavos: Value(dados.maoDeObraCentavos),
          totalCentavos: Value(dados.totalCentavos),
          oficina: Value(RegistrosLocais.textoOpcional(dados.oficina)),
          observacao: Value(RegistrosLocais.textoOpcional(dados.observacao)),
          atualizadoEm: Value(agora),
        );
        if (id == null) {
          await _banco
              .into(_banco.manutencoes)
              .insert(
                campos.copyWith(
                  id: Value(registro),
                  veiculoId: Value(veiculoId),
                  issuer: Value(_registros.veiculos.issuer),
                  subject: Value(_registros.veiculos.subject),
                ),
              );
        } else {
          await (_banco.update(
            _banco.manutencoes,
          )..where((t) => t.id.equals(id))).write(campos);
        }
        await _registros.gravarLeituraVinculada(
          leitura,
          veiculoId: veiculoId,
          data: data,
          km: dados.km,
          motivo: motivo,
          agora: agora,
          origem: OrigemLeitura.manutencao,
          manutencaoId: registro,
        );
        return registro;
      })
      .then((registro) async {
        await _registros.notificarOdometroAlterado(veiculoId);
        return registro;
      });

  Future<void> excluir(String id) => _marcarExclusao(id, _registros.agora());

  Future<void> desfazerExclusao(String id) => _marcarExclusao(id, null);

  /// Exclusão reversível: a manutenção e a leitura saem e voltam juntas.
  Future<void> _marcarExclusao(String id, DateTime? quando) async {
    final veiculoId = await _banco.transaction(() async {
      final agora = _registros.agora();
      final atual =
          await (_banco.select(_banco.manutencoes)..where(
                (t) =>
                    t.id.equals(id) &
                    _registros.veiculos.escopoDe(t.issuer, t.subject),
              ))
              .getSingleOrNull();
      if (atual == null) {
        throw const RegistroInvalido('Manutenção não encontrada.');
      }
      await (_banco.update(_banco.manutencoes)..where(
            (t) =>
                t.id.equals(id) &
                _registros.veiculos.escopoDe(t.issuer, t.subject),
          ))
          .write(
            ManutencoesCompanion(
              excluidoEm: Value(quando),
              atualizadoEm: Value(agora),
            ),
          );
      await (_banco.update(
        _banco.leiturasOdometro,
      )..where((t) => t.manutencaoId.equals(id))).write(
        LeiturasOdometroCompanion(
          excluidoEm: Value(quando),
          atualizadoEm: Value(agora),
        ),
      );
      if (quando == null) {
        // Conflito desfaz a transação: a manutenção continua excluída.
        final leitura = await (_banco.select(
          _banco.leiturasOdometro,
        )..where((t) => t.manutencaoId.equals(id))).getSingleOrNull();
        if (leitura == null) {
          throw const RegistroInvalido(
            'Manutenção sem leitura de odômetro vinculada.',
          );
        }
        await _registros.validarLeituraRestaurada(leitura);
      }
      return atual.veiculoId;
    });
    await _registros.notificarOdometroAlterado(veiculoId);
  }
}
