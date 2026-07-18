import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_icons.dart';
import '../../../core/formatters.dart';
import '../../../data/database.dart';
import '../../../domain/tx_type.dart';
import '../../providers.dart';
import '../../widgets/dialogs.dart';

class RecurringFormScreen extends ConsumerStatefulWidget {
  final RecurringRow? existing;

  const RecurringFormScreen({super.key, this.existing});

  @override
  ConsumerState<RecurringFormScreen> createState() =>
      _RecurringFormScreenState();
}

class _RecurringFormScreenState extends ConsumerState<RecurringFormScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  int? _categoryId;
  late int _day;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _amountCtrl =
        TextEditingController(text: e == null ? '' : formatMiles(e.amount));
    _categoryId = e?.categoryId;
    _day = e?.dayOfMonth ?? 1;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  bool get _canSave =>
      _nameCtrl.text.trim().isNotEmpty &&
      parseCopInput(_amountCtrl.text) > 0 &&
      _categoryId != null;

  Future<void> _save() async {
    final repo = ref.read(recurringRepoProvider);
    final name = _nameCtrl.text.trim();
    final amount = parseCopInput(_amountCtrl.text);
    if (_isEditing) {
      await repo.update(widget.existing!.id,
          name: name,
          amount: amount,
          categoryId: _categoryId!,
          dayOfMonth: _day);
    } else {
      await repo.insert(
          name: name, amount: amount, categoryId: _categoryId!, dayOfMonth: _day);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirmAction(
      context,
      title: 'Eliminar recurrente',
      message:
          'Se eliminará "${widget.existing!.name}". Los gastos ya registrados se conservan.',
    );
    if (!ok || !mounted) return;
    await ref.read(recurringRepoProvider).delete(widget.existing!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cats = ref.watch(categoriesProvider).value ?? const <CategoryRow>[];
    final expenseCats = [for (final c in cats) if (c.type == TxType.expense) c];

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar recurrente' : 'Nuevo recurrente'),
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
              hintText: 'Netflix, cuota del celular…',
              counterText: '',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [CopInputFormatter()],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Monto mensual',
              prefixText: r'$ ',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 20),
          Text('Categoría', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in expenseCats)
                ChoiceChip(
                  avatar: Icon(iconForKey(c.icon),
                      size: 18,
                      color: _categoryId == c.id
                          ? theme.colorScheme.onSecondaryContainer
                          : Color(c.color)),
                  label: Text(c.name),
                  selected: _categoryId == c.id,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _categoryId = c.id),
                ),
            ],
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<int>(
            initialValue: _day,
            decoration: InputDecoration(
              labelText: 'Día de cobro',
              helperText:
                  'En meses cortos se cobra el último día del mes.',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
            items: [
              for (var d = 1; d <= 31; d++)
                DropdownMenuItem(value: d, child: Text('Día $d')),
            ],
            onChanged: (v) => setState(() => _day = v ?? 1),
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16)),
            onPressed: _canSave ? _save : null,
            child: Text(_isEditing ? 'Guardar cambios' : 'Crear recurrente',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 12),
          Text(
            'Cuando llegue el día de cobro, el gasto NO se registra solo: aparece en Notificaciones y tú lo confirmas.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
