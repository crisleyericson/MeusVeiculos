import 'package:drift/drift.dart';

/// Colunas comuns dos registros financeiros (schema 8). O escopo segue o de
/// `veiculos`: `issuer`/`subject` nulos = uso local sem conta. A exclusão é
/// reversível (`excluidoEm`). Valores sempre em centavos inteiros.
mixin _RegistroFinanceiro on Table {
  TextColumn get id => text()();

  TextColumn get issuer => text().nullable()();

  TextColumn get subject => text().nullable()();

  DateTimeColumn get criadoEm => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get atualizadoEm =>
      dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get excluidoEm => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Categorias **personalizadas** (as iniciais ficam em enum no código).
/// Arquiva-se em vez de excluir. O nome é único por escopo e tipo sem acento
/// nem caixa (`nomeNormalizado`, índices parciais em `BancoLocal`).
@DataClassName('CategoriaFinanceiraLinha')
class CategoriasFinanceiras extends Table with _RegistroFinanceiro {
  /// `despesa` ou `receita`.
  TextColumn get tipo => text()();

  TextColumn get nome => text()();

  TextColumn get nomeNormalizado => text()();

  BoolColumn get ativa => boolean().withDefault(const Constant(true))();

  @override
  List<String> get customConstraints => [
    "CHECK (tipo IN ('despesa', 'receita'))",
    'CHECK (length(trim(nome)) > 0 AND length(nome_normalizado) > 0)',
    'CHECK ((issuer IS NULL) = (subject IS NULL))',
  ];
}

/// Despesa avulsa do veículo. O km vive na leitura de odômetro vinculada
/// (`leituras_odometro.despesa_id`), nunca aqui. Exatamente um entre
/// `categoriaPadrao` (enum) e `categoriaId` (personalizada).
@DataClassName('DespesaLinha')
class Despesas extends Table with _RegistroFinanceiro {
  TextColumn get veiculoId => text()();

  DateTimeColumn get dataHora => dateTime()();

  TextColumn get categoriaPadrao => text().nullable()();

  TextColumn get categoriaId => text().nullable()();

  TextColumn get descricao => text().nullable()();

  IntColumn get valorCentavos => integer()();

  TextColumn get formaPagamento => text().nullable()();

  TextColumn get estabelecimento => text().nullable()();

  TextColumn get observacao => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (valor_centavos > 0 AND valor_centavos <= 999999999)',
    'CHECK ((categoria_padrao IS NULL) <> (categoria_id IS NULL))',
    'CHECK ((issuer IS NULL) = (subject IS NULL))',
  ];
}

/// Receita do veículo. Não tem odômetro.
@DataClassName('ReceitaLinha')
class Receitas extends Table with _RegistroFinanceiro {
  TextColumn get veiculoId => text()();

  DateTimeColumn get dataHora => dateTime()();

  TextColumn get categoriaPadrao => text().nullable()();

  TextColumn get categoriaId => text().nullable()();

  TextColumn get descricao => text().nullable()();

  IntColumn get valorCentavos => integer()();

  TextColumn get formaRecebimento => text().nullable()();

  /// Quem pagou (cliente/origem).
  TextColumn get origem => text().nullable()();

  TextColumn get observacao => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (valor_centavos > 0 AND valor_centavos <= 999999999)',
    'CHECK ((categoria_padrao IS NULL) <> (categoria_id IS NULL))',
    'CHECK ((issuer IS NULL) = (subject IS NULL))',
  ];
}
