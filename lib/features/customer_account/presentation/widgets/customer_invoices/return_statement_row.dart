import 'package:flutter/material.dart';
import 'package:mivet_app/core/theme/app_color_scheme_extension.dart';
import 'package:mivet_app/core/theme/app_text_styles.dart';
import 'package:mivet_app/core/utils/responsive_extension.dart';
import 'package:mivet_app/features/customer_account/domain/entities/invoice_return.dart';

class ReturnStatementRow extends StatelessWidget {
  final InvoiceReturn salesReturn;
  final VoidCallback onTap;

  const ReturnStatementRow({
    super.key,
    required this.salesReturn,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final date = salesReturn.date;
    final dateLabel =
        '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';

    return InkWell(
      borderRadius: BorderRadius.circular(14.r),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        child: Row(
          children: [
            Icon(Icons.chevron_left, color: colors.textMuted, size: 18.sp),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    salesReturn.code,
                    style: AppTextStyles.cairoMedium16
                        .copyWith(color: colors.text, fontSize: 12.sp),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '$dateLabel  •  على الفاتورة ${salesReturn.invoiceCode}',
                    style: AppTextStyles.almaraiRegular14
                        .copyWith(color: colors.textMuted, fontSize: 10.sp),
                  ),
                ],
              ),
            ),
            Text(
              '-${salesReturn.total.toStringAsFixed(2)} ج.م',
              style: AppTextStyles.cairoMedium16
                  .copyWith(color: colors.statusNotReached, fontSize: 12.sp),
            ),
            SizedBox(width: 8.w),
            Text(
              'مرتجع',
              style: AppTextStyles.cairoMedium16
                  .copyWith(color: colors.statusNotReached, fontSize: 10.sp),
            ),
          ],
        ),
      ),
    );
  }
}
