import 'package:mivet_app/core/utils/number_format.dart';
import 'package:flutter/material.dart';
import 'package:mivet_app/core/theme/app_color_scheme_extension.dart';
import 'package:mivet_app/core/theme/app_text_styles.dart';
import 'package:mivet_app/core/utils/responsive_extension.dart';
import '../../domain/models/product_model.dart';

Future<void> showAddToVehicleDialog(
  BuildContext context, {
  required ProductModel product,
  required Future<String?> Function(double quantity, int minThreshold) onConfirm,
}) {
  return showDialog(
    context: context,
    builder: (context) => _AddToVehicleDialog(
      product: product,
      onConfirm: onConfirm,
    ),
  );
}

class _AddToVehicleDialog extends StatefulWidget {
  final ProductModel product;
  final Future<String?> Function(double quantity, int minThreshold) onConfirm;

  const _AddToVehicleDialog({
    required this.product,
    required this.onConfirm,
  });

  @override
  State<_AddToVehicleDialog> createState() => _AddToVehicleDialogState();
}

class _AddToVehicleDialogState extends State<_AddToVehicleDialog> {
  late final TextEditingController _quantityController;
  late final TextEditingController _thresholdController;
  String? _errorMessage;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController();
    _thresholdController = TextEditingController(
      text: '${widget.product.minStockThreshold}',
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final quantity = parseDecimal(_quantityController.text) ?? 0;
    final threshold = int.tryParse(_thresholdController.text) ??
        widget.product.minStockThreshold;

    if (quantity <= 0) {
      setState(() => _errorMessage = 'أدخل كمية صحيحة');
      return;
    }

    if (threshold < 0) {
      setState(() => _errorMessage = 'أدخل حد أدنى صحيح');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final error = await widget.onConfirm(quantity, threshold);

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = error;
      });
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
      ),
      backgroundColor: colors.surface,
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'إضافة ${widget.product.name} للعربية',
              style: AppTextStyles.cairoMedium16.copyWith(
                color: colors.text,
                fontSize: 15.sp,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              'أدخل الكمية الموجودة فعليًا في العربية',
              style: AppTextStyles.almaraiRegular14.copyWith(
                color: colors.textMuted,
                fontSize: 11.sp,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 18.h),
            Text(
              'الكمية',
              style: AppTextStyles.almaraiRegular14.copyWith(
                color: colors.textMuted,
                fontSize: 11.sp,
              ),
            ),
            SizedBox(height: 6.h),
            TextField(
              controller: _quantityController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [DecimalInputFormatter()],
              textAlign: TextAlign.center,
              style: AppTextStyles.cairoMedium16.copyWith(
                color: colors.text,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: colors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(color: colors.border),
                ),
              ),
            ),
            SizedBox(height: 14.h),
            Text(
              'الحد الأدنى في العربية',
              style: AppTextStyles.almaraiRegular14.copyWith(
                color: colors.textMuted,
                fontSize: 11.sp,
              ),
            ),
            SizedBox(height: 6.h),
            TextField(
              controller: _thresholdController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: AppTextStyles.cairoMedium16.copyWith(
                color: colors.text,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: colors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide(color: colors.border),
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              SizedBox(height: 10.h),
              Text(
                _errorMessage!,
                style: AppTextStyles.almaraiRegular14.copyWith(
                  color: colors.statusNotReached,
                  fontSize: 11.sp,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            SizedBox(height: 22.h),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      decoration: BoxDecoration(
                        color: colors.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'إلغاء',
                        style: AppTextStyles.cairoMedium16.copyWith(
                          color: colors.text,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: GestureDetector(
                    onTap: _isSubmitting ? null : _submit,
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      alignment: Alignment.center,
                      child: _isSubmitting
                          ? SizedBox(
                              width: 16.w,
                              height: 16.w,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'إضافة',
                              style: AppTextStyles.cairoMedium16.copyWith(
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
