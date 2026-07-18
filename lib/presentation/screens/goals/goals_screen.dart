import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../data/database.dart';
import '../../../domain/goal_analytics.dart';
import '../../../domain/month_key.dart';
import '../../providers.dart';
import '../../theme.dart';
import '../../widgets/empty_state.dart';
import 'goal_detail_screen.dart';
import 'goal_form_screen.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalsProvider);
    final saved = ref.watch(goalSavedProvider).value ?? const <int, int>{};

    return goalsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (goals) {
        if (goals.isEmpty) {
          return EmptyState(
            icon: Icons.savings_outlined,
            title: 'Aún no tienes metas',
            message:
                'Crea una meta de ahorro con fecha límite, o un bolsillo abierto para separar plata simbólicamente.',
            actionLabel: 'Nueva meta',
            onAction: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const GoalFormScreen())),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            for (final g in goals)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _GoalCard(goal: g, saved: saved[g.id] ?? 0),
              ),
          ],
        );
      },
    );
  }
}

class _GoalCard extends ConsumerWidget {
  final GoalRow goal;
  final int saved;

  const _GoalCard({required this.goal, required this.saved});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final target = goal.targetAmount;
    final now = DateTime.now();

    Widget? statusChip;
    if (target != null && target > 0) {
      if (saved >= target) {
        statusChip = _StatusChip(
            label: '¡Cumplida!', color: incomeColor, icon: Icons.emoji_events);
      } else if (goal.deadline != null) {
        final expected = expectedSavedByNow(
            now: now,
            createdAt: goal.createdAt,
            target: target,
            deadline: goal.deadline!);
        final onTrack = saved >= expected;
        statusChip = _StatusChip(
          label: onTrack ? 'Al día' : 'Atrasada',
          color: onTrack ? incomeColor : expenseColor,
          icon: onTrack ? Icons.trending_up : Icons.trending_down,
        );
      }
    }

    final daysLeft = goal.deadline == null
        ? null
        : dateOnly(goal.deadline!).difference(dateOnly(now)).inDays;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => GoalDetailScreen(goalId: goal.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(goal.name,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ),
                  ?statusChip,
                ],
              ),
              const SizedBox(height: 10),
              if (target != null && target > 0) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatCop(saved),
                        style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary)),
                    Text('  de ${formatCop(target)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: (saved / target).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text('${((saved / target) * 100).round()} %',
                        style: theme.textTheme.labelMedium),
                    const Spacer(),
                    if (daysLeft != null)
                      Text(
                        daysLeft >= 0
                            ? 'Quedan $daysLeft días'
                            : 'Venció hace ${-daysLeft} días',
                        style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ] else ...[
                Text(formatCop(saved),
                    style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary)),
                const SizedBox(height: 4),
                Text('Bolsillo abierto, sin meta fija',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _StatusChip(
      {required this.label, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
