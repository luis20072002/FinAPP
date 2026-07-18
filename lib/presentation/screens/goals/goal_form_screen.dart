import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../data/database.dart';
import '../../../domain/month_key.dart';
import '../../providers.dart';
import '../../widgets/dialogs.dart';

class GoalFormScreen extends ConsumerStatefulWidget {
  final GoalRow? existing;

  const GoalFormScreen({super.key, this.existing});

  @override
  ConsumerState<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends ConsumerState<GoalFormScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _targetCtrl;
  DateTime? _deadline;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _targetCtrl = TextEditingController(
        text: e?.targetAmount == null ? '' : formatMiles(e!.targetAmount!));
    _deadline = e?.deadline;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final repo = ref.read(goalRepoProvider);
    final name = _nameCtrl.text.trim();
    final parsed = parseCopInput(_targetCtrl.text);
    final target = parsed > 0 ? parsed : null;
    if (_isEditing) {
      await repo.update(widget.existing!.id,
          name: name, target: target, deadline: _deadline);
    } else {
      await repo.insert(name: name, target: target, deadline: _deadline);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirmAction(
      context,
      title: 'Eliminar meta',
      message:
          'Se eliminará "${widget.existing!.name}" junto con todo su historial de aportes.',
    );
    if (!ok || !mounted) return;
    await ref.read(goalRepoProvider).delete(widget.existing!.id);
    if (!mounted) return;
    // Salir del formulario y del detalle (si se llegó desde allí).
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? now.add(const Duration(days: 90)),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 20),
      helpText: 'Fecha límite de la meta',
    );
    if (picked != null) setState(() => _deadline = dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar meta' : 'Nueva meta'),
        actions: [
          if (_isEditing)
            IconButton(
                tooltip: 'Eliminar',
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          TextField(
            controller: _nameCtrl,
            autofocus: !_isEditing,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 60,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Nombre',
              hintText: 'Viaje, moto, fondo de emergencia…',
              counterText: '',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _targetCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [CopInputFormatter()],
            decoration: InputDecoration(
              labelText: 'Monto objetivo (opcional)',
              prefixText: r'$ ',
              helperText:
                  'Déjalo vacío para un bolsillo abierto, sin meta fija.',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 20),
          Text('Fecha límite (opcional)', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Row(
            children: [
              ActionChip(
                avatar: const Icon(Icons.event, size: 18),
                label: Text(_deadline == null
                    ? 'Sin fecha límite'
                    : formatDateLong(_deadline!)),
                onPressed: _pickDeadline,
              ),
              if (_deadline != null)
                IconButton(
                  tooltip: 'Quitar fecha',
                  onPressed: () => setState(() => _deadline = null),
                  icon: const Icon(Icons.close, size: 20),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Con fecha límite, FinAPP te dice cuánto ahorrar por mes, semana y día, y si vas al día o atrasado.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16)),
            onPressed: _nameCtrl.text.trim().isEmpty ? null : _save,
            child: Text(_isEditing ? 'Guardar cambios' : 'Crear meta',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
