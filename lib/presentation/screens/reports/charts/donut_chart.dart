import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/formatters.dart';
import '../../../../data/database.dart';

/// Dona de gasto por categoría con porcentajes y leyenda.
class DonutChart extends StatelessWidget {
  /// Pares (categoría, total) ya ordenados de mayor a menor.
  final List<({CategoryRow? category, int total})> data;
  final int totalExpense;

  const DonutChart({super.key, required this.data, required this.totalExpense});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (data.isEmpty || totalExpense <= 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text('Sin gastos en el período seleccionado.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      );
    }

    // Las categorías pequeñas se agrupan en "Otras" para que la dona respire.
    const maxSlices = 6;
    final main = data.take(maxSlices).toList();
    final restTotal =
        data.skip(maxSlices).fold<int>(0, (s, e) => s + e.total);

    final slices = <({String name, Color color, int total})>[
      for (final e in main)
        (
          name: e.category?.name ?? 'Sin categoría',
          color: e.category == null
              ? theme.colorScheme.outline
              : Color(e.category!.color),
          total: e.total,
        ),
      if (restTotal > 0)
        (name: 'Otras', color: theme.colorScheme.outline, total: restTotal),
    ];

    return Column(
      children: [
        SizedBox(
          height: 210,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 52,
                  startDegreeOffset: -90,
                  sections: [
                    for (final s in slices)
                      PieChartSectionData(
                        value: s.total.toDouble(),
                        color: s.color,
                        radius: 42,
                        showTitle: s.total / totalExpense >= 0.08,
                        title:
                            '${(s.total / totalExpense * 100).round()}%',
                        titleStyle: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.black.withValues(alpha: 0.75),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Gastos',
                      style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                  Text(formatCopCompact(totalExpense),
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final s in slices)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                      color: s.color,
                      borderRadius: BorderRadius.circular(3)),
                ),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(s.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall)),
                Text('${(s.total / totalExpense * 100).round()} %  ',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                Text(formatCop(s.total),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
      ],
    );
  }
}
