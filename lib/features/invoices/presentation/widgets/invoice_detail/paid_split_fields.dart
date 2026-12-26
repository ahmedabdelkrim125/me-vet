import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mivet_app/features/customer_account/presentation/widgets/payment_method_selector.dart';
import 'package:mivet_app/features/home/presentation/models/payment_split_row.dart';

class PaidSplitFields extends StatelessWidget {
  final List<PaymentSplitRow> rows;
  final VoidCallback onChanged;
  final VoidCallback onAdd;
  final ValueChanged<PaymentSplitRow> onRemove;

  const PaidSplitFields({
    super.key,
    required this.rows,
    required this.onChanged,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isSplit = rows.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in rows) ...[
          if (isSplit)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                onPressed: () => onRemove(row),
                icon: const Icon(Icons.close, size: 18),
                visualDensity: VisualDensity.compact,
              ),
            ),
          PaymentMethodSelector(
            value: row.method,
            onChanged: (method) {
              row.method = method;
              onChanged();
            },
          ),
          if (isSplit) ...[
            const SizedBox(height: 8),
            TextField(
              key: ObjectKey(row),
              controller: row.amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              onChanged: (_) => onChanged(),
              decoration: const InputDecoration(
                labelText: 'المبلغ',
                suffixText: 'ج.م',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add),
          label: const Text('إضافة طريقة دفع تانية'),
        ),
      ],
    );
  }
}
