import 'package:flutter/material.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../data/branch_models.dart';

class BranchFormDialog extends StatefulWidget {
  const BranchFormDialog({
    required this.branch,
    required this.onSave,
    super.key,
  });

  final Branch? branch;
  final Future<Branch> Function(String name, String address, bool active)
  onSave;

  @override
  State<BranchFormDialog> createState() => _BranchFormDialogState();
}

class _BranchFormDialogState extends State<BranchFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.branch?.name);
  late final _address = TextEditingController(text: widget.branch?.address);
  late bool _active = widget.branch?.active ?? true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await widget.onSave(
        _name.text.trim(),
        _address.text.trim(),
        _active,
      );
      if (mounted) Navigator.of(context).pop(saved);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException
            ? error.message
            : 'No se pudo guardar la sucursal.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      scrollable: true,
      title: Text(widget.branch == null ? 'Nueva sucursal' : 'Editar sucursal'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.sm,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              enabled: !_saving,
              decoration: const InputDecoration(labelText: 'Nombre'),
              textInputAction: TextInputAction.next,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Ingresa el nombre.'
                  : null,
            ),
            TextFormField(
              controller: _address,
              enabled: !_saving,
              decoration: const InputDecoration(labelText: 'Dirección'),
              textInputAction: TextInputAction.done,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Ingresa la dirección.'
                  : null,
            ),
            if (widget.branch != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sucursal activa'),
                value: _active,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _active = value),
              ),
            if (_saving)
              const LinearProgressIndicator(
                semanticsLabel: 'Guardando sucursal',
              ),
            if (_error case final message?)
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(widget.branch == null ? 'Crear' : 'Guardar'),
        ),
      ],
    ),
  );
}
