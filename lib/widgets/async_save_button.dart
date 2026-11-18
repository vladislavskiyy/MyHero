import 'package:flutter/material.dart';

class AsyncSaveButton extends StatefulWidget {
  const AsyncSaveButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onSave,
    this.style,
  });
  final String label;
  final IconData icon;
  final Future<void> Function()? onSave;
  final ButtonStyle? style;
  @override
  State<AsyncSaveButton> createState() => _AsyncSaveButtonState();
}

class _AsyncSaveButtonState extends State<AsyncSaveButton> {
  bool _saving = false;
  Future<void> _save() async {
    if (_saving || widget.onSave == null) return;
    setState(() => _saving = true);
    try {
      await widget.onSave!();
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is FormatException
                  ? error.message
                  : 'Не удалось сохранить. Попробуйте ещё раз.',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
    style: widget.style,
    onPressed: _saving || widget.onSave == null ? null : _save,
    icon: _saving
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(widget.icon),
    label: Text(_saving ? 'Сохраняю...' : widget.label),
  );
}
