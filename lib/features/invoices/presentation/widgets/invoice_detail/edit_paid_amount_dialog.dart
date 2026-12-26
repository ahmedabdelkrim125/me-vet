import 'package:mivet_app/features/home/presentation/models/payment_split_row.dart';
import 'package:mivet_app/features/invoices/presentation/widgets/invoice_detail/paid_split_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mivet_app/core/theme/app_color_scheme_extension.dart';
import 'package:mivet_app/features/customer_account/domain/entities/payment_method.dart';

typedef EditPaidInput = ({double amount, List<PaymentSplitEntry> payments});

class EditPaidAmountDialog extends StatefulWidget {
  final double total;
  final double paid;

  const EditPaidAmountDialog({
    super.key,
    required this.total,
    required this.paid,
  });

  @override
  State<EditPaidAmountDialog> createState() => _EditPaidAmountDialogState();
}

class _EditPaidAmountDialogState extends State<EditPaidAmountDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: _format(widget.paid));
  final List<PaymentSplitRow> _rows = [
    PaymentSplitRow()..method = PaymentMethod.cash,
  ];
  final List<PaymentSplitRow> _removed = [];

  List<PaymentSplitEntry> _paymentsFor(double added) => [
        for (final row in _rows)
          if (row.method != null)
            PaymentSplitEntry(
              method: row.method!,
              amount: _rows.length == 1
                  ? double.parse(added.toStringAsFixed(2))
                  : double.parse(row.amount.toStringAsFixed(2)),
            ),
      ];

  bool _isComplete(double added) {
    final payments = _paymentsFor(added);
    if (payments.length != _rows.length) return false;
    if (payments.any((p) => p.amount <= 0)) return false;
    final total = payments.fold<double>(0, (sum, p) => sum + p.amount);
    return (total - added).abs() < 0.005;
  }

  double get _entered => _rows.fold<double>(0, (sum, row) => sum + row.amount);

  String _format(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  double? _parse(String text) {
    final value = double.tryParse(text.trim());
    if (value == null) return null;
    return double.parse(value.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _controller.dispose();
    for (final row in [..._rows, ..._removed]) {
      row.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mutedStyle = TextStyle(
      fontSize: 12,
      color: context.colors.textMuted,
    );

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller,
      builder: (context, value, _) {
        final parsed = _parse(value.text);
        final isIncrease = parsed != null && parsed > widget.paid;
        final isDecrease = parsed != null && parsed < widget.paid;
        final added = isIncrease ? parsed - widget.paid : 0.0;
        final valid = parsed != null &&
            parsed >= 0 &&
            (isDecrease || (isIncrease && _isComplete(added)));

        return AlertDialog(
          title: const Text('تعديل المبلغ المدفوع'),
          scrollable: true,
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('إجمالي الفاتورة: ${_format(widget.total)} ج.م'),
                const SizedBox(height: 4),
                Text('إجمالي المدفوع مع الفاتورة: ${_format(widget.paid)} ج.م'),
                const SizedBox(height: 12),
                TextField(
                  controller: _controller,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'المبلغ المدفوع الجديد',
                    suffixText: 'ج.م',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (isIncrease) ...[
                  const SizedBox(height: 8),
                  Text(
                    'هيتسجّل تحصيل ${_format(parsed - widget.paid)} ج.م على الفاتورة دي، وأي زيادة عن قيمتها بتتخصم من مديونية العميل السابقة، ولو مفيش مديونية بتبقى رصيد للعميل.',
                    style: mutedStyle,
                  ),
                  const SizedBox(height: 12),
                  PaidSplitFields(
                    rows: _rows,
                    onChanged: () => setState(() {}),
                    onAdd: () => setState(() => _rows.add(PaymentSplitRow())),
                    onRemove: (row) => setState(() {
                      _rows.remove(row);
                      _removed.add(row);
                    }),
                  ),
                  if (_rows.length > 1)
                    Text(
                      'المتبقي توزيعه: ${(added - _entered).toStringAsFixed(2)} ج.م',
                      style: mutedStyle,
                    ),
                ],
                if (isDecrease) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${_format(widget.paid - parsed)} ج.م هيتشالوا من المدفوع مع الفاتورة دي، وهيرجعوا مستحقين على العميل.',
                    style: mutedStyle,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: valid
                  ? () => Navigator.pop<EditPaidInput>(
                        context,
                        (
                          amount: parsed,
                          payments: isIncrease
                              ? _paymentsFor(added)
                              : const <PaymentSplitEntry>[],
                        ),
                      )
                  : null,
              child: const Text('تأكيد'),
            ),
          ],
        );
      },
    );
  }
}
