import 'package:drift/drift.dart';

import '../domain/tx_type.dart';

part 'database.g.dart';

// ---------------------------------------------------------------------------
// Esquema
//
// Decisiones de almacenamiento (ver README):
//  - Montos como INTEGER (COP no usa centavos; nunca double para dinero).
//  - Fechas como INTEGER (epoch en segundos, mapeo por defecto de drift).
//  - `lastConfirmedMonth` como índice de mes compacto (año*12 + mes-1).
//  - Índices solo en las columnas por las que se filtra (fecha, categoría).
// ---------------------------------------------------------------------------

@DataClassName('CategoryRow')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  IntColumn get type => intEnum<TxType>()();
  TextColumn get icon => text().withLength(min: 1, max: 32)();
  IntColumn get color => integer()(); // ARGB
  /// Las categorías "Otros" de cada tipo son del sistema: no se pueden
  /// eliminar porque reciben los movimientos de categorías eliminadas.
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
}

@DataClassName('TransactionRow')
@TableIndex(name: 'idx_transactions_date', columns: {#date})
@TableIndex(name: 'idx_transactions_category', columns: {#categoryId})
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get type => intEnum<TxType>()();
  IntColumn get amount => integer()(); // COP, siempre positivo
  IntColumn get categoryId => integer().references(Categories, #id)();
  DateTimeColumn get date => dateTime()(); // normalizada a medianoche
  TextColumn get note => text().nullable().withLength(max: 200)();
  /// Si el gasto nació de confirmar un recurrente, referencia a su origen.
  IntColumn get sourceRecurringId => integer()
      .nullable()
      .references(RecurringExpenses, #id, onDelete: KeyAction.setNull)();
}

@DataClassName('GoalRow')
class Goals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  IntColumn get targetAmount => integer().nullable()(); // null = bolsillo abierto
  DateTimeColumn get deadline => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('GoalContributionRow')
@TableIndex(name: 'idx_contributions_goal', columns: {#goalId})
class GoalContributions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get goalId =>
      integer().references(Goals, #id, onDelete: KeyAction.cascade)();
  IntColumn get amount => integer()(); // negativo = retiro
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().nullable().withLength(max: 200)();
}

@DataClassName('RecurringRow')
class RecurringExpenses extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  IntColumn get amount => integer()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  IntColumn get dayOfMonth => integer()(); // 1–31; meses cortos se ajustan
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  /// monthKey (año*12 + mes-1) del último período ya confirmado u omitido.
  IntColumn get lastConfirmedMonth => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

@DriftDatabase(tables: [
  Categories,
  Transactions,
  Goals,
  GoalContributions,
  RecurringExpenses,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await seedDefaultCategories();
        },
        beforeOpen: (details) async {
          // Necesario para que apliquen los ON DELETE (cascade / set null).
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// Categorías iniciales en español. Las "Otros" son del sistema.
  Future<void> seedDefaultCategories() async {
    Future<void> add(String name, TxType type, String icon, int color,
        {bool system = false}) {
      return into(categories).insert(CategoriesCompanion.insert(
        name: name,
        type: type,
        icon: icon,
        color: color,
        isSystem: Value(system),
      ));
    }

    // Gastos
    await add('Comida', TxType.expense, 'restaurant', 0xFFEF6C57);
    await add('Transporte', TxType.expense, 'bus', 0xFF4FA3E3);
    await add('Servicios', TxType.expense, 'bolt', 0xFFF7CE45);
    await add('Arriendo', TxType.expense, 'home', 0xFF7986CB);
    await add('Ocio', TxType.expense, 'game', 0xFFB07CE8);
    await add('Salud', TxType.expense, 'health', 0xFFE57BB1);
    await add('Educación', TxType.expense, 'school', 0xFF4DB6AC);
    await add('Suscripciones', TxType.expense, 'subs', 0xFFF2A33C);
    await add('Otros', TxType.expense, 'category', 0xFF90A4AE, system: true);
    // Ingresos
    await add('Salario', TxType.income, 'work', 0xFF2EBD85);
    await add('Freelance', TxType.income, 'laptop', 0xFF4FA3E3);
    await add('Regalos', TxType.income, 'gift', 0xFFE57BB1);
    await add('Otros', TxType.income, 'cash', 0xFF90A4AE, system: true);
  }
}
