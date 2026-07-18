import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/goal_repository.dart';
import '../data/repositories/recurring_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../domain/aggregations.dart';
import '../domain/recurring_logic.dart';
import '../domain/time_range.dart';
import '../domain/tx_type.dart';

// ---------------------------------------------------------------------------
// Infraestructura
// ---------------------------------------------------------------------------

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(driftDatabase(name: 'finapp'));
  ref.onDispose(db.close);
  return db;
});

final categoryRepoProvider =
    Provider((ref) => CategoryRepository(ref.watch(databaseProvider)));
final transactionRepoProvider =
    Provider((ref) => TransactionRepository(ref.watch(databaseProvider)));
final goalRepoProvider =
    Provider((ref) => GoalRepository(ref.watch(databaseProvider)));
final recurringRepoProvider =
    Provider((ref) => RecurringRepository(ref.watch(databaseProvider)));

// ---------------------------------------------------------------------------
// Rango de tiempo global (dashboard, movimientos e informes lo comparten)
// ---------------------------------------------------------------------------

class RangeNotifier extends Notifier<TimeRange> {
  @override
  TimeRange build() => TimeRange.thisMonth(DateTime.now());

  void set(TimeRange range) => state = range;

  void setPreset(RangePreset preset) {
    final now = DateTime.now();
    state = switch (preset) {
      RangePreset.thisMonth => TimeRange.thisMonth(now),
      RangePreset.lastMonth => TimeRange.lastMonth(now),
      RangePreset.last3Months => TimeRange.last3Months(now),
      RangePreset.thisYear => TimeRange.thisYear(now),
      RangePreset.custom => state, // el custom llega por set()
    };
  }
}

final rangeProvider =
    NotifierProvider<RangeNotifier, TimeRange>(RangeNotifier.new);

// ---------------------------------------------------------------------------
// Categorías
// ---------------------------------------------------------------------------

final categoriesProvider = StreamProvider<List<CategoryRow>>(
    (ref) => ref.watch(categoryRepoProvider).watchAll());

/// Mapa id → categoría para resolver nombre/ícono/color sin joins.
final categoriesMapProvider = Provider<Map<int, CategoryRow>>((ref) {
  final list = ref.watch(categoriesProvider).value ?? const <CategoryRow>[];
  return {for (final c in list) c.id: c};
});

// ---------------------------------------------------------------------------
// Movimientos
// ---------------------------------------------------------------------------

TxData _toTxData(TransactionRow r) =>
    (amount: r.amount, type: r.type, date: r.date, categoryId: r.categoryId);

/// Movimientos del rango global (alimenta dashboard e informes).
final rangeTxProvider = StreamProvider<List<TransactionRow>>((ref) {
  final range = ref.watch(rangeProvider);
  return ref.watch(transactionRepoProvider).watchInRange(range);
});

final periodTotalsProvider = Provider<PeriodTotals>((ref) {
  final txs = ref.watch(rangeTxProvider).value ?? const <TransactionRow>[];
  return totalsOf(txs.map(_toTxData));
});

/// Gasto por categoría del rango global, de mayor a menor.
final expenseByCategoryProvider =
    Provider<List<({int categoryId, int total})>>((ref) {
  final txs = ref.watch(rangeTxProvider).value ?? const <TransactionRow>[];
  return expenseByCategory(txs.map(_toTxData));
});

final monthlyTotalsProvider = Provider<List<MonthTotals>>((ref) {
  final txs = ref.watch(rangeTxProvider).value ?? const <TransactionRow>[];
  return monthlyTotals(txs.map(_toTxData), ref.watch(rangeProvider));
});

final cumulativeBalanceProvider =
    Provider<List<({DateTime date, int cumulative})>>((ref) {
  final txs = ref.watch(rangeTxProvider).value ?? const <TransactionRow>[];
  return cumulativeBalance(
      txs.map(_toTxData), ref.watch(rangeProvider), DateTime.now());
});

// --- Filtros de la lista de movimientos ------------------------------------

class TxFilter {
  final TxType? type; // null = todos
  final int? categoryId; // null = todas
  final String search;
  const TxFilter({this.type, this.categoryId, this.search = ''});
}

class TxFilterNotifier extends Notifier<TxFilter> {
  @override
  TxFilter build() => const TxFilter();

  void setType(TxType? type) => state =
      TxFilter(type: type, categoryId: state.categoryId, search: state.search);

  void setCategory(int? categoryId) => state =
      TxFilter(type: state.type, categoryId: categoryId, search: state.search);

  void setSearch(String search) => state =
      TxFilter(type: state.type, categoryId: state.categoryId, search: search);
}

final txFilterProvider =
    NotifierProvider<TxFilterNotifier, TxFilter>(TxFilterNotifier.new);

final filteredTxProvider = StreamProvider<List<TransactionRow>>((ref) {
  final range = ref.watch(rangeProvider);
  final f = ref.watch(txFilterProvider);
  return ref.watch(transactionRepoProvider).watchFiltered(
      range: range, type: f.type, categoryId: f.categoryId);
});

/// Aplica la búsqueda de texto (nota, monto o nombre de categoría) en memoria.
final searchedTxProvider = Provider<List<TransactionRow>>((ref) {
  final txs = ref.watch(filteredTxProvider).value ?? const <TransactionRow>[];
  final q = ref.watch(txFilterProvider).search.trim().toLowerCase();
  if (q.isEmpty) return txs;
  final cats = ref.watch(categoriesMapProvider);
  final qDigits = q.replaceAll(RegExp(r'[^0-9]'), '');
  return [
    for (final t in txs)
      if ((t.note?.toLowerCase().contains(q) ?? false) ||
          (cats[t.categoryId]?.name.toLowerCase().contains(q) ?? false) ||
          (qDigits.isNotEmpty && t.amount.toString().contains(qDigits)))
        t
  ];
});

// ---------------------------------------------------------------------------
// Metas
// ---------------------------------------------------------------------------

final goalsProvider =
    StreamProvider<List<GoalRow>>((ref) => ref.watch(goalRepoProvider).watchAll());

final goalSavedProvider = StreamProvider<Map<int, int>>(
    (ref) => ref.watch(goalRepoProvider).watchSavedByGoal());

final goalProvider = StreamProvider.family<GoalRow?, int>(
    (ref, id) => ref.watch(goalRepoProvider).watchGoal(id));

final goalContributionsProvider =
    StreamProvider.family<List<GoalContributionRow>, int>(
        (ref, id) => ref.watch(goalRepoProvider).watchContributions(id));

// ---------------------------------------------------------------------------
// Recurrentes y cobros pendientes
// ---------------------------------------------------------------------------

final recurringProvider = StreamProvider<List<RecurringRow>>(
    (ref) => ref.watch(recurringRepoProvider).watchAll());

RecurringData _toRecurringData(RecurringRow r) => RecurringData(
      id: r.id,
      name: r.name,
      amount: r.amount,
      categoryId: r.categoryId,
      dayOfMonth: r.dayOfMonth,
      active: r.active,
      lastConfirmedMonth: r.lastConfirmedMonth,
      createdAt: r.createdAt,
    );

/// Cobros pendientes de confirmar (alimenta el badge de la campana).
/// Se recalcula con cada cambio en la tabla de recurrentes.
final pendingChargesProvider = StreamProvider<List<PendingCharge>>((ref) {
  return ref.watch(recurringRepoProvider).watchAll().map((rows) =>
      computePendingCharges(rows.map(_toRecurringData), DateTime.now()));
});

final pendingCountProvider = Provider<int>(
    (ref) => ref.watch(pendingChargesProvider).value?.length ?? 0);
