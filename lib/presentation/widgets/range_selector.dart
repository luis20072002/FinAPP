import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../domain/time_range.dart';
import '../providers.dart';

/// Chip que muestra el rango de tiempo global y permite cambiarlo
/// (presets o rango personalizado fecha a fecha).
class RangeSelectorChip extends ConsumerWidget {
  const RangeSelectorChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(rangeProvider);
    return ActionChip(
      avatar: const Icon(Icons.calendar_month, size: 18),
      label: Text(rangeLabel(range)),
      onPressed: () => _showRangeSheet(context, ref),
    );
  }

  Future<void> _showRangeSheet(BuildContext context, WidgetRef ref) async {
    final current = ref.read(rangeProvider);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        Widget option(RangePreset preset, String label) {
          final selected = current.preset == preset;
          return ListTile(
            title: Text(label),
            trailing: selected
                ? Icon(Icons.check, color: Theme.of(ctx).colorScheme.primary)
                : null,
            onTap: () {
              ref.read(rangeProvider.notifier).setPreset(preset);
              Navigator.pop(ctx);
            },
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              option(RangePreset.thisMonth, 'Este mes'),
              option(RangePreset.lastMonth, 'Mes anterior'),
              option(RangePreset.last3Months, 'Últimos 3 meses'),
              option(RangePreset.thisYear, 'Este año'),
              ListTile(
                title: const Text('Personalizado…'),
                trailing: current.preset == RangePreset.custom
                    ? Icon(Icons.check,
                        color: Theme.of(ctx).colorScheme.primary)
                    : null,
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickCustomRange(context, ref, current);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickCustomRange(
      BuildContext context, WidgetRef ref, TimeRange current) async {
    final now = DateTime.now();
    final lastAllowed = DateTime(now.year + 1, 12, 31);
    var initialEnd = current.lastDay;
    if (initialEnd.isAfter(lastAllowed)) initialEnd = lastAllowed;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: lastAllowed,
      initialDateRange: DateTimeRange(start: current.start, end: initialEnd),
      helpText: 'Elige el rango de fechas',
      saveText: 'Aplicar',
    );
    if (picked != null) {
      ref
          .read(rangeProvider.notifier)
          .set(TimeRange.custom(picked.start, picked.end));
    }
  }
}
