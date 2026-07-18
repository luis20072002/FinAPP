import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/formatters.dart';

/// Línea de balance acumulado (ingresos − gastos) a lo largo del rango.
class BalanceLineChart extends StatelessWidget {
  final List<({DateTime date, int cumulative})> points;

  const BalanceLineChart({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (points.length < 2) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text('Aún no hay suficientes movimientos para dibujar la línea.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      );
    }

    final start = points.first.date;
    final spots = [
      for (final p in points)
        FlSpot(p.date.difference(start).inDays.toDouble(),
            p.cumulative.toDouble()),
    ];
    final minVal = points.fold<int>(0, (m, p) => min(m, p.cumulative));
    final maxVal = points.fold<int>(0, (m, p) => max(m, p.cumulative));
    var minY = minVal * 1.15;
    var maxY = maxVal * 1.15;
    if (minY == 0 && maxY == 0) maxY = 1;
    if (minY > 0) minY = 0;
    final lastX = spots.last.x;
    final bottomInterval = max(lastX / 3, 1).toDouble();
    final lineColor = theme.colorScheme.primary;

    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
                color:
                    theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
                strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          extraLinesData: ExtraLinesData(horizontalLines: [
            // Línea de cero: separa balance positivo de negativo.
            HorizontalLine(
              y: 0,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
              strokeWidth: 1,
              dashArray: [5, 5],
            ),
          ]),
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 46,
                getTitlesWidget: (value, meta) => Text(
                  formatCopCompact(value),
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: bottomInterval,
                getTitlesWidget: (value, meta) {
                  if (value > lastX) return const SizedBox.shrink();
                  final d = start.add(Duration(days: value.round()));
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(formatDayMonth(d),
                        style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) =>
                  theme.colorScheme.surfaceContainerHighest,
              getTooltipItems: (touchedSpots) => [
                for (final s in touchedSpots)
                  LineTooltipItem(
                    '${formatDayMonth(start.add(Duration(days: s.x.round())))}\n'
                    '${formatCop(s.y.round())}',
                    TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.2,
              preventCurveOverShooting: true,
              color: lineColor,
              barWidth: 2.5,
              dotData: FlDotData(show: spots.length <= 16),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    lineColor.withValues(alpha: 0.22),
                    lineColor.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
