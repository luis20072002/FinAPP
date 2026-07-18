import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../data/database.dart';
import '../../providers.dart';
import '../../widgets/category_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/range_selector.dart';
import 'charts/balance_line_chart.dart';
import 'charts/donut_chart.dart';
import 'charts/monthly_bars_chart.dart';

/// Informes con los cinco gráficos, todos respetando el rango seleccionado.
class ReportsScreen extends ConsumerWidget {
  final ValueChanged<int> onNavigate;

  const ReportsScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final txAsync = ref.watch(rangeTxProvider);
    if (txAsync.isLoading && !txAsync.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    final txs = txAsync.value ?? const [];
    final totals = ref.watch(periodTotalsProvider);
    final byCategory = ref.watch(expenseByCategoryProvider);
    final monthly = ref.watch(monthlyTotalsProvider);
    final linePoints = ref.watch(cumulativeBalanceProvider);
    final catsMap = ref.watch(categoriesMapProvider);
    final goals = ref.watch(goalsProvider).value ?? const <GoalRow>[];
    final saved = ref.watch(goalSavedProvider).value ?? const <int, int>{};

    final goalsWithTarget = [
      for (final g in goals)
        if (g.targetAmount != null && g.targetAmount! > 0) g
    ]..sort((a, b) {
        final pa = (saved[a.id] ?? 0) / a.targetAmount!;
        final pb = (saved[b.id] ?? 0) / b.targetAmount!;
        return pb.compareTo(pa);
      });

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Align(alignment: Alignment.centerLeft, child: RangeSelectorChip()),
        const SizedBox(height: 12),
        if (txs.isEmpty)
          EmptyState(
            icon: Icons.insights_outlined,
            title: 'Sin datos en este período',
            message:
                'Registra movimientos, cambia el rango de tiempo o carga datos de ejemplo desde Más.',
          )
        else ...[
          _ChartCard(
            title: 'Gasto por categoría',
            child: DonutChart(
              data: [
                for (final e in byCategory)
                  (category: catsMap[e.categoryId], total: e.total)
              ],
              totalExpense: totals.expense,
            ),
          ),
          _ChartCard(
            title: 'Ingresos vs. gastos por mes',
            child: MonthlyBarsChart(data: monthly),
          ),
          _ChartCard(
            title: 'Balance acumulado',
            subtitle: 'Parte de 0 al inicio del rango y suma ingresos − gastos',
            child: BalanceLineChart(points: linePoints),
          ),
          _ChartCard(
            title: 'Top categorías de gasto',
            child: byCategory.isEmpty
                ? Text('Sin gastos en el período.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant))
                : Column(
                    children: [
                      for (final e in byCategory.take(5))
                        CategoryBar(
                          category: catsMap[e.categoryId],
                          amount: e.total,
                          maxAmount: byCategory.first.total,
                          percent: totals.expense > 0
                              ? e.total / totals.expense
                              : null,
                        ),
                    ],
                  ),
          ),
        ],
        _ChartCard(
          title: 'Progreso de metas',
          child: goalsWithTarget.isEmpty
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('No tienes metas con monto objetivo.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () => onNavigate(3),
                      child: const Text('Ir a Metas'),
                    ),
                  ],
                )
              : Column(
                  children: [
                    for (final g in goalsWithTarget)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(g.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium),
                                ),
                                Text(
                                  '${(((saved[g.id] ?? 0) / g.targetAmount!) * 100).round()} %',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: ((saved[g.id] ?? 0) / g.targetAmount!)
                                    .clamp(0.0, 1.0),
                                minHeight: 7,
                                backgroundColor:
                                    theme.colorScheme.surfaceContainerHighest,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${formatCop(saved[g.id] ?? 0)} de ${formatCop(g.targetAmount!)}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _ChartCard(
      {required this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!,
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
              const SizedBox(height: 14),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
