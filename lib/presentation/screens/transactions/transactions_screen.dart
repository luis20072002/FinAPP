import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../data/database.dart';
import '../../../domain/month_key.dart';
import '../../../domain/tx_type.dart';
import '../../providers.dart';
import '../../theme.dart';
import '../../widgets/category_avatar.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/range_selector.dart';
import '../../widgets/tx_tile.dart';
import 'transaction_form_screen.dart';

/// Lista cronológica de movimientos agrupada por día, con filtros por tipo,
/// categoría, rango de tiempo y búsqueda por texto/monto.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() =>
      _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  bool _searchOpen = false;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) {
        _searchCtrl.clear();
        ref.read(txFilterProvider.notifier).setSearch('');
      }
    });
  }

  Future<void> _pickCategory() async {
    final cats = ref.read(categoriesProvider).value ?? const <CategoryRow>[];
    final filter = ref.read(txFilterProvider);
    final visible = filter.type == null
        ? cats
        : [for (final c in cats) if (c.type == filter.type) c];
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.clear_all),
              title: const Text('Todas las categorías'),
              onTap: () {
                ref.read(txFilterProvider.notifier).setCategory(null);
                Navigator.pop(ctx);
              },
            ),
            for (final c in visible)
              ListTile(
                leading: CategoryAvatar(category: c, size: 34),
                title: Text(c.name),
                subtitle: Text(c.type.label,
                    style: Theme.of(ctx).textTheme.labelSmall),
                trailing: filter.categoryId == c.id
                    ? Icon(Icons.check,
                        color: Theme.of(ctx).colorScheme.primary)
                    : null,
                onTap: () {
                  ref.read(txFilterProvider.notifier).setCategory(c.id);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filter = ref.watch(txFilterProvider);
    final async = ref.watch(filteredTxProvider);
    final txs = ref.watch(searchedTxProvider);
    final catsMap = ref.watch(categoriesMapProvider);
    final selectedCat =
        filter.categoryId == null ? null : catsMap[filter.categoryId];

    // Agrupar por día conservando el orden (ya viene descendente).
    final groups = <DateTime, List<TransactionRow>>{};
    for (final t in txs) {
      groups.putIfAbsent(dateOnly(t.date), () => []).add(t);
    }
    final today = dateOnly(DateTime.now());

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              const Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: RangeSelectorChip(),
                ),
              ),
              IconButton(
                tooltip: 'Buscar',
                onPressed: _toggleSearch,
                icon: Icon(_searchOpen ? Icons.search_off : Icons.search),
              ),
            ],
          ),
        ),
        if (_searchOpen)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: TextField(
              controller: _searchCtrl,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Buscar por nota, monto o categoría',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (v) =>
                  ref.read(txFilterProvider.notifier).setSearch(v),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<int>(
                  style: const ButtonStyle(
                      visualDensity: VisualDensity.compact),
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Todos')),
                    ButtonSegment(value: 1, label: Text('Gastos')),
                    ButtonSegment(value: 2, label: Text('Ingresos')),
                  ],
                  selected: {
                    filter.type == null ? 0 : (filter.type!.isIncome ? 2 : 1)
                  },
                  onSelectionChanged: (s) {
                    final notifier = ref.read(txFilterProvider.notifier);
                    notifier.setType(switch (s.first) {
                      1 => TxType.expense,
                      2 => TxType.income,
                      _ => null,
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(
                avatar: selectedCat == null
                    ? const Icon(Icons.filter_list, size: 18)
                    : null,
                label: Text(selectedCat?.name ?? 'Categoría',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                selected: selectedCat != null,
                onSelected: (_) => _pickCategory(),
                onDeleted: selectedCat == null
                    ? null
                    : () =>
                        ref.read(txFilterProvider.notifier).setCategory(null),
              ),
            ],
          ),
        ),
        Expanded(
          child: async.isLoading
              ? const Center(child: CircularProgressIndicator())
              : txs.isEmpty
                  ? EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'No hay movimientos',
                      message:
                          'Ajusta los filtros o registra un movimiento con el botón +.',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      children: [
                        for (final entry in groups.entries) ...[
                          _DayHeader(
                              date: entry.key,
                              today: today,
                              txs: entry.value),
                          Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              children: [
                                for (final t in entry.value)
                                  Dismissible(
                                    key: ValueKey('tx-${t.id}'),
                                    direction: DismissDirection.endToStart,
                                    background: Container(
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.only(
                                          right: 24),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.errorContainer,
                                        borderRadius:
                                            BorderRadius.circular(16),
                                      ),
                                      child: Icon(Icons.delete,
                                          color: theme
                                              .colorScheme.onErrorContainer),
                                    ),
                                    confirmDismiss: (_) => confirmAction(
                                      context,
                                      title: 'Eliminar movimiento',
                                      message:
                                          'Esta acción no se puede deshacer.',
                                    ),
                                    onDismissed: (_) async {
                                      await ref
                                          .read(transactionRepoProvider)
                                          .delete(t.id);
                                      if (context.mounted) {
                                        showAppSnackBar(
                                            context, 'Movimiento eliminado');
                                      }
                                    },
                                    child: TxTile(
                                      tx: t,
                                      category: catsMap[t.categoryId],
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                TransactionFormScreen(
                                                    existing: t)),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
        ),
      ],
    );
  }
}

class _DayHeader extends StatelessWidget {
  final DateTime date;
  final DateTime today;
  final List<TransactionRow> txs;

  const _DayHeader(
      {required this.date, required this.today, required this.txs});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var net = 0;
    for (final t in txs) {
      net += t.type.isIncome ? t.amount : -t.amount;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(formatDayHeader(date, today),
                style: theme.textTheme.labelLarge
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
          Text(
            formatCop(net),
            style: theme.textTheme.labelMedium?.copyWith(
                color: net >= 0
                    ? incomeColor.withValues(alpha: 0.85)
                    : expenseColor.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }
}
