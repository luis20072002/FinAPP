import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../data/database.dart';
import '../../../domain/goal_analytics.dart';
import '../../../domain/month_key.dart';
import '../../providers.dart';
import '../../theme.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import 'goal_form_screen.dart';

/// Detalle de una meta: progreso, todos los cálculos (ritmo, requerido,
/// proyección, adelantado/atrasado) e historial de aportes.
class GoalDetailScreen extends ConsumerWidget {
  final int goalId;

  const GoalDetailScreen({super.key, required this.goalId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final goal = ref.watch(goalProvider(goalId)).value;
    final contribs =
        ref.watch(goalContributionsProvider(goalId)).value ?? const [];

    if (goal == null) {
      // La meta fue eliminada mientras la pantalla estaba abierta.
      return const Scaffold(body: SizedBox.shrink());
    }

    final stats = computeGoalStats(
      now: DateTime.now(),
      createdAt: goal.createdAt,
      target: goal.targetAmount,
      deadline: goal.deadline,
      contributions: [
        for (final c in contribs) (amount: c.amount, date: c.date)
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(goal.name),
        actions: [
          IconButton(
            tooltip: 'Editar',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => GoalFormScreen(existing: goal)),
            ),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _HeaderCard(goal: goal, stats: stats),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _showContributionSheet(context, ref,
                      withdrawal: false, saved: stats.saved),
                  icon: const Icon(Icons.add),
                  label: const Text('Aporte'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showContributionSheet(context, ref,
                      withdrawal: true, saved: stats.saved),
                  icon: const Icon(Icons.remove),
                  label: const Text('Retiro'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _StatsSection(stats: stats, goal: goal),
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 8),
            child: Text('Historial de aportes',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),
          if (contribs.isEmpty)
            EmptyState(
              icon: Icons.savings_outlined,
              title: 'Sin aportes todavía',
              message: 'Agrega tu primer aporte con el botón de arriba.',
            )
          else
            Card(
              child: Column(
                children: [
                  for (final c in contribs)
                    ListTile(
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (c.amount >= 0 ? incomeColor : expenseColor)
                              .withValues(alpha: 0.14),
                        ),
                        child: Icon(
                          c.amount >= 0 ? Icons.add : Icons.remove,
                          size: 18,
                          color: c.amount >= 0 ? incomeColor : expenseColor,
                        ),
                      ),
                      title: Text(
                        formatCopSigned(c.amount, isIncome: c.amount >= 0),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: c.amount >= 0 ? incomeColor : expenseColor,
                        ),
                      ),
                      subtitle: Text([
                        formatDateShort(c.date),
                        if (c.note != null && c.note!.isNotEmpty) c.note!,
                      ].join(' · ')),
                      trailing: IconButton(
                        tooltip: 'Eliminar aporte',
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () async {
                          final ok = await confirmAction(
                            context,
                            title: 'Eliminar aporte',
                            message:
                                'Se restará del total ahorrado de la meta.',
                          );
                          if (!ok) return;
                          await ref
                              .read(goalRepoProvider)
                              .deleteContribution(c.id);
                        },
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showContributionSheet(BuildContext context, WidgetRef ref,
      {required bool withdrawal, required int saved}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: _ContributionSheet(
            goalId: goalId, withdrawal: withdrawal, saved: saved),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final GoalRow goal;
  final GoalStats stats;

  const _HeaderCard({required this.goal, required this.stats});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final target = stats.target;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ahorrado',
                style: theme.textTheme.labelLarge
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 4),
            Text(formatCop(stats.saved),
                style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary)),
            if (target != null && target > 0) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: (stats.progress ?? 0).clamp(0.0, 1.0),
                  minHeight: 10,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${((stats.progress ?? 0) * 100).round()} % de ${formatCop(target)}'
                '${stats.completed ? '' : ' · faltan ${formatCop(stats.remaining ?? 0)}'}',
                style: theme.textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (stats.completed)
                  _chip(context, Icons.emoji_events, '¡Meta cumplida!',
                      incomeColor)
                else if (stats.onTrack != null)
                  _chip(
                    context,
                    stats.onTrack! ? Icons.trending_up : Icons.trending_down,
                    stats.onTrack! ? 'Vas al día' : 'Vas atrasado',
                    stats.onTrack! ? incomeColor : expenseColor,
                  ),
                if (goal.deadline != null)
                  _chip(
                    context,
                    Icons.event,
                    stats.daysLeft == 0
                        ? 'Vence hoy o ya venció'
                        : 'Vence ${formatDateShort(goal.deadline!)} · ${stats.daysLeft} días',
                    theme.colorScheme.primary,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(
      BuildContext context, IconData icon, String label, Color color) {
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

class _StatsSection extends StatelessWidget {
  final GoalStats stats;
  final GoalRow goal;

  const _StatsSection({required this.stats, required this.goal});

  @override
  Widget build(BuildContext context) {
    final tiles = <({String label, String value})>[
      if (stats.requiredPerMonth != null)
        (label: 'Necesitas al mes', value: formatCop(stats.requiredPerMonth!)),
      if (stats.requiredPerWeek != null)
        (
          label: 'Necesitas a la semana',
          value: formatCop(stats.requiredPerWeek!)
        ),
      if (stats.requiredPerDay != null)
        (label: 'Necesitas al día', value: formatCop(stats.requiredPerDay!)),
      if (stats.expectedByNow != null)
        (label: 'Plan a hoy', value: formatCop(stats.expectedByNow!)),
      (
        label: 'Ritmo actual',
        value: stats.actualPerMonth == null
            ? '—'
            : '${formatCop(stats.actualPerMonth!)} /mes'
      ),
      (
        label: 'Fecha proyectada',
        value: stats.completed
            ? '¡Ya la cumpliste!'
            : stats.projectedEnd == null
                ? '—'
                : formatDateShort(stats.projectedEnd!)
      ),
      (
        label: 'Aporte promedio',
        value: stats.avgContribution == null
            ? '—'
            : formatCop(stats.avgContribution!)
      ),
      (
        label: 'Frecuencia',
        value: stats.contributionsPerMonth == null
            ? '—'
            : '${stats.contributionsPerMonth!.toStringAsFixed(1).replaceAll('.', ',')} aportes/mes'
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.35,
      children: [
        for (final t in tiles)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(t.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(t.value,
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ContributionSheet extends ConsumerStatefulWidget {
  final int goalId;
  final bool withdrawal;
  final int saved;

  const _ContributionSheet(
      {required this.goalId, required this.withdrawal, required this.saved});

  @override
  ConsumerState<_ContributionSheet> createState() =>
      _ContributionSheetState();
}

class _ContributionSheetState extends ConsumerState<_ContributionSheet> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  DateTime _date = dateOnly(DateTime.now());
  String? _error;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = parseCopInput(_amountCtrl.text);
    if (amount <= 0) return;
    if (widget.withdrawal && amount > widget.saved) {
      setState(
          () => _error = 'No puedes retirar más de lo ahorrado en la meta.');
      return;
    }
    await ref.read(goalRepoProvider).addContribution(
          goalId: widget.goalId,
          amount: widget.withdrawal ? -amount : amount,
          date: _date,
          note: _noteCtrl.text,
        );
    if (!mounted) return;
    Navigator.pop(context);
    showAppSnackBar(
        context, widget.withdrawal ? 'Retiro registrado' : 'Aporte agregado');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isW = widget.withdrawal;
    final today = dateOnly(DateTime.now());
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isW ? 'Registrar retiro' : 'Agregar aporte',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          TextField(
            controller: _amountCtrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [CopInputFormatter()],
            onChanged: (_) => setState(() => _error = null),
            style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: isW ? expenseColor : incomeColor),
            decoration: InputDecoration(
              labelText: 'Monto',
              prefixText: r'$ ',
              errorText: _error,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ActionChip(
                avatar: const Icon(Icons.event, size: 18),
                label: Text(_date == today ? 'Hoy' : formatDateShort(_date)),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2015),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() => _date = dateOnly(picked));
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 200,
            decoration: InputDecoration(
              labelText: 'Nota (opcional)',
              counterText: '',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              child: Text(isW ? 'Registrar retiro' : 'Agregar aporte'),
            ),
          ),
        ],
      ),
    );
  }
}
