import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../domain/tx_type.dart';
import '../../providers.dart';
import '../../theme.dart';
import '../../widgets/category_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/range_selector.dart';
import '../../widgets/section_header.dart';
import '../../widgets/tx_tile.dart';
import '../notifications/notifications_screen.dart';
import '../transactions/transaction_form_screen.dart';

class DashboardScreen extends ConsumerWidget {
  final ValueChanged<int> onNavigate;

  const DashboardScreen({super.key, required this.onNavigate});

  void _addTx(BuildContext context, TxType type) {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => TransactionFormScreen(initialType: type)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final txAsync = ref.watch(rangeTxProvider);
    if (txAsync.isLoading && !txAsync.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    final totals = ref.watch(periodTotalsProvider);
    final txs = txAsync.value ?? const [];
    final topCats = ref.watch(expenseByCategoryProvider);
    final catsMap = ref.watch(categoriesMapProvider);
    final pending = ref.watch(pendingCountProvider);

    final balanceColor = totals.balance >= 0 ? incomeColor : expenseColor;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Align(alignment: Alignment.centerLeft, child: RangeSelectorChip()),
        const SizedBox(height: 12),

        // --- Balance del período ---
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Balance del período',
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 6),
                Text(
                  formatCop(totals.balance),
                  style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700, color: balanceColor),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _MiniTotal(
                        label: 'Ingresos',
                        amount: totals.income,
                        color: incomeColor,
                        icon: Icons.arrow_downward),
                    const SizedBox(width: 12),
                    _MiniTotal(
                        label: 'Gastos',
                        amount: totals.expense,
                        color: expenseColor,
                        icon: Icons.arrow_upward),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // --- Alta rápida ---
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: expenseColor.withValues(alpha: 0.18),
                  foregroundColor: expenseColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () => _addTx(context, TxType.expense),
                icon: const Icon(Icons.remove),
                label: const Text('Gasto',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: incomeColor.withValues(alpha: 0.18),
                  foregroundColor: incomeColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () => _addTx(context, TxType.income),
                icon: const Icon(Icons.add),
                label: const Text('Ingreso',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),

        // --- Recurrentes pendientes ---
        if (pending > 0) ...[
          const SizedBox(height: 12),
          Card(
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
            child: ListTile(
              leading: Icon(Icons.notifications_active,
                  color: theme.colorScheme.primary),
              title: Text(pending == 1
                  ? 'Tienes 1 cobro por confirmar'
                  : 'Tienes $pending cobros por confirmar'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              ),
            ),
          ),
        ],

        if (txs.isEmpty)
          EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Sin movimientos en este período',
            message:
                'Registra tu primer gasto o ingreso con los botones de arriba.',
          )
        else ...[
          // --- Top gastos ---
          if (topCats.isNotEmpty) ...[
            SectionHeader('Top gastos del período',
                actionLabel: 'Ver informes', onAction: () => onNavigate(2)),
            Card(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Column(
                  children: [
                    for (final c in topCats.take(3))
                      CategoryBar(
                        category: catsMap[c.categoryId],
                        amount: c.total,
                        maxAmount: topCats.first.total,
                        percent: totals.expense > 0
                            ? c.total / totals.expense
                            : null,
                      ),
                  ],
                ),
              ),
            ),
          ],

          // --- Últimos movimientos ---
          SectionHeader('Últimos movimientos',
              actionLabel: 'Ver todos', onAction: () => onNavigate(1)),
          Card(
            child: Column(
              children: [
                for (final t in txs.take(5))
                  TxTile(
                    tx: t,
                    category: catsMap[t.categoryId],
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => TransactionFormScreen(existing: t)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _MiniTotal extends StatelessWidget {
  final String label;
  final int amount;
  final Color color;
  final IconData icon;

  const _MiniTotal(
      {required this.label,
      required this.amount,
      required this.color,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 4),
                Text(label,
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatCop(amount),
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: color, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
