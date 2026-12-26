import 'package:mivet_app/core/utils/number_format.dart';
import 'package:flutter/material.dart';
import 'package:mivet_app/features/customer_account/domain/entities/invoice_return.dart';
import 'package:mivet_app/features/invoices/presentation/widgets/invoice_detail/invoice_info_card.dart';
import 'package:mivet_app/features/invoices/presentation/widgets/invoice_detail/invoice_info_row.dart';

class InvoiceReturnsCard extends StatelessWidget {
  final List<InvoiceReturn> returns;

  const InvoiceReturnsCard({super.key, required this.returns});

  @override
  Widget build(BuildContext context) {
    return InvoiceInfoCard(
      children: [
        for (final salesReturn in returns) ...[
          InvoiceInfoRow(
            label: 'مرتجع ${salesReturn.code}',
            value: '${salesReturn.total.toStringAsFixed(2)} ج.م',
            highlight: true,
          ),
          for (final line in salesReturn.lines)
            InvoiceInfoRow(
              label: '${line.productName} × ${formatQuantity(line.quantity)}',
              value: '${line.total.toStringAsFixed(2)} ج.م',
            ),
        ],
      ],
    );
  }
}
