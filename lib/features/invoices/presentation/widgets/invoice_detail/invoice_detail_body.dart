import 'package:mivet_app/features/customer_account/domain/entities/invoice_return.dart';
import 'package:mivet_app/features/invoices/presentation/widgets/invoice_detail/invoice_returns_card.dart';
import 'package:flutter/material.dart';
import 'package:mivet_app/core/theme/app_color_scheme_extension.dart';
import 'package:mivet_app/core/theme/app_text_styles.dart';
import 'package:mivet_app/core/utils/responsive_extension.dart';
import 'package:mivet_app/features/invoices/data/invoices_repository.dart';
import 'package:mivet_app/features/invoices/presentation/widgets/invoice_detail/invoice_admin_badge.dart';
import 'package:mivet_app/features/invoices/presentation/widgets/invoice_detail/invoice_info_card.dart';
import 'package:mivet_app/features/invoices/presentation/widgets/invoice_detail/invoice_info_row.dart';
import 'package:mivet_app/features/invoices/presentation/widgets/invoice_detail/invoice_item_row.dart';
import 'package:mivet_app/features/invoices/presentation/widgets/invoice_detail/invoice_note_card.dart';
import 'package:mivet_app/features/invoices/presentation/widgets/invoice_detail/invoice_payment_actions.dart';
import 'package:mivet_app/features/invoices/presentation/widgets/invoice_detail/invoice_totals_card.dart';

class InvoiceDetailBody extends StatelessWidget {
  final InvoiceFullDetail detail;
  final double laterCollections;
  final double applicableCredit;
  final InvoiceAccountSummary? accountSummary;
  final List<InvoiceReturn> returns;
  final VoidCallback onCollectPayment;
  final VoidCallback onApplyCredit;

  const InvoiceDetailBody({
    super.key,
    required this.detail,
    required this.laterCollections,
    required this.applicableCredit,
    this.accountSummary,
    this.returns = const [],
    required this.onCollectPayment,
    required this.onApplyCredit,
  });

  String get _formattedDate {
    final date = detail.date;
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}/$month/$day';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final notes = detail.notes;
    final lastEditReason = detail.lastEditReason;

    return ListView(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h),
      children: [
        if (detail.isFromAdmin) ...[
          InvoiceAdminBadge(creatorName: detail.creatorName),
          SizedBox(height: 12.h),
        ],
        InvoiceInfoCard(
          children: [
            InvoiceInfoRow(label: 'التاريخ', value: _formattedDate),
            InvoiceInfoRow(label: 'الحالة', value: detail.statusLabel),
          ],
        ),
        SizedBox(height: 16.h),
        Text(
          'المنتجات',
          style: AppTextStyles.cairoMedium16.copyWith(
            color: colors.text,
            fontSize: 13.sp,
          ),
        ),
        SizedBox(height: 8.h),
        for (final item in detail.items) InvoiceItemTile(item: item),
        SizedBox(height: 16.h),
        if (returns.isNotEmpty) ...[
          InvoiceReturnsCard(returns: returns),
          SizedBox(height: 16.h),
        ],
        InvoiceTotalsCard(
          returnedTotal:
              returns.fold<double>(0, (sum, item) => sum + item.total),
          detail: detail,
          accountSummary: accountSummary,
          laterCollections: laterCollections,
        ),
        InvoicePaymentActions(
          detail: detail,
          applicableCredit: applicableCredit,
          onCollectPayment: onCollectPayment,
          onApplyCredit: onApplyCredit,
        ),
        if (notes != null && notes.isNotEmpty)
          InvoiceNoteCard(label: 'ملاحظات', value: notes),
        if (lastEditReason != null && lastEditReason.isNotEmpty)
          InvoiceNoteCard(label: 'ملاحظة آخر تعديل', value: lastEditReason),
      ],
    );
  }
}
