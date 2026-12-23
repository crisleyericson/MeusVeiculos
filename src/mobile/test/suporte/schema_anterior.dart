import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

/// Remove a estrutura do schema 8 (financeiro) de um banco recém-criado, para
/// que testes de migração simulem bases gravadas por versões anteriores.
/// Só apaga o que a B.2 acrescentou; não toca em nenhum outro dado.
Future<void> removerEstruturaSchema8(BancoLocal b) async {
  for (final t in ['receitas', 'despesas', 'categorias_financeiras']) {
    await b.customStatement('DROP TABLE IF EXISTS $t');
  }
  await b.customStatement(
    'DROP TRIGGER IF EXISTS leituras_odometro_despesa_ins',
  );
  await b.customStatement(
    'DROP TRIGGER IF EXISTS leituras_odometro_despesa_upd',
  );
  await b.customStatement(
    'DROP INDEX IF EXISTS leituras_odometro_despesa_unica',
  );
  await b.customStatement(
    'ALTER TABLE leituras_odometro DROP COLUMN despesa_id',
  );
}
