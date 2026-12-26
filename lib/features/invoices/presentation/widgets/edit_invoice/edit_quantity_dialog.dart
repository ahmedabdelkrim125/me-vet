import 'package:mivet_app/core/utils/number_format.dart';
import 'package:flutter/material.dart';

class EditQuantityDialog extends StatefulWidget {
  final double quantity;

  const EditQuantityDialog({super.key, required this.quantity});

  @override
  State<EditQuantityDialog> createState() => _EditQuantityDialogState();
}

class _EditQuantityDialogState extends State<EditQuantityDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: formatQuantity(widget.quantity));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final parsed = parseDecimal(_controller.text);
    if (parsed == null || parsed <= 0) return;
    Navigator.pop(context, parsed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تعديل الكمية'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: const [DecimalInputFormatter()],
        decoration: const InputDecoration(labelText: 'الكمية الجديدة'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(onPressed: _confirm, child: const Text('حفظ')),
      ],
    );
  }
}
